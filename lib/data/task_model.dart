import 'package:hive/hive.dart';

part 'task_model.g.dart';

@HiveType(typeId: 0)
class Task extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String title;

  @HiveField(2)
  String description;

  @HiveField(3)
  DateTime deadline;

  @HiveField(4)
  bool isDone;

  Task({
    required this.id,
    required this.title,
    required this.description,
    required this.deadline,
    this.isDone = false,
  });
}
