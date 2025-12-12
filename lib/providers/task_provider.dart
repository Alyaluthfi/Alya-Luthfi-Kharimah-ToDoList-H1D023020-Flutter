import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import '../data/task_model.dart';
import '../services/notification_service.dart';

class TaskProvider extends ChangeNotifier {
  late Box<Task> _taskBox;
  List<Task> _tasks = [];
  String _filter = 'All'; 
  Timer? _timer;

  String get filter => _filter;

  List<Task> get tasks {
    if (_filter == 'Ongoing') {
      return _tasks.where((task) => !task.isDone).toList();
    }
    if (_filter == 'Done') {
      return _tasks.where((task) => task.isDone).toList();
    }
    return _tasks;
  }

  Future<void> init() async {
    _taskBox = await Hive.openBox<Task>('tasks');
    _tasks = _taskBox.values.toList();
    _checkOverdueTasks(); // Check on startup
    _sortTasks();
    notifyListeners();
    
    // Check every minute
    _timer = Timer.periodic(const Duration(seconds: 30), (timer) {
      _checkOverdueTasks();
    });
  }
  
  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  final _alertStreamController = StreamController<Task>.broadcast();
  Stream<Task> get alertStream => _alertStreamController.stream;
  final Set<String> _alertedTaskIds = {};

  void _checkOverdueTasks() {
    bool hasChanges = false;
    final now = DateTime.now();
    
    for (var task in _tasks) {
      if (task.isDone) continue;

      // Check for overdue
      if (task.deadline.isBefore(now)) {
        task.isDone = true;
        task.save();
        hasChanges = true;
        NotificationService().cancelNotification(task.id.hashCode);
        continue;
      }

      // Check for 2-minute warning (In-App Alert)
      // We check if the time difference is between 0 and 2 minutes + buffer
      final difference = task.deadline.difference(now);
      if (difference.inSeconds > 0 && difference.inSeconds <= 130 && !_alertedTaskIds.contains(task.id)) {
        _alertStreamController.add(task);
        _alertedTaskIds.add(task.id);
      }
    }
    
    if (hasChanges) {
      notifyListeners();
    }
  }



  void _sortTasks() {
    _tasks.sort((a, b) => a.deadline.compareTo(b.deadline));
  }

  Future<void> addTask(String title, String description, DateTime deadline) async {
    final task = Task(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: title,
      description: description,
      deadline: deadline,
    );
    await _taskBox.put(task.id, task);
    _tasks.add(task);
    _sortTasks();
    notifyListeners();

    _scheduleNotification(task);
  }

  Future<void> editTask(Task task, String newTitle, String newDescription, DateTime newDeadline) async {
    task.title = newTitle;
    task.description = newDescription;
    task.deadline = newDeadline;
    await task.save();
    
    NotificationService().cancelNotification(task.id.hashCode);
    _scheduleNotification(task);
    
    _sortTasks();
    notifyListeners();
  }

  Future<void> toggleTaskStatus(Task task) async {
    task.isDone = !task.isDone;
    await task.save();
    notifyListeners();

    if (task.isDone) {
      NotificationService().cancelNotification(task.id.hashCode);
    } else {
      _scheduleNotification(task);
    }
  }

  Future<void> deleteTask(Task task) async {
    await NotificationService().cancelNotification(task.id.hashCode);
    await task.delete();
    _tasks.remove(task);
    notifyListeners();
  }

  void setFilter(String filter) {
    _filter = filter;
    notifyListeners();
  }

  Future<void> _scheduleNotification(Task task) async {
    // Notify 2 minutes before deadline
    final scheduledTime = task.deadline.subtract(const Duration(minutes: 2));
    if (scheduledTime.isAfter(DateTime.now())) {
       await NotificationService().scheduleNotification(
        task.id.hashCode,
        'Upcoming Deadline: ${task.title}',
        'Your task is due in 2 minutes!',
        scheduledTime,
      );
    }
  }
}
