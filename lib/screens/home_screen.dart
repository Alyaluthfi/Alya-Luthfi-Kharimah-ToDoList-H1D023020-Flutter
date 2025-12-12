import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/task_provider.dart';
import '../data/task_model.dart';
import 'add_task_dialog.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Listen for deadline alerts
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<TaskProvider>(context, listen: false).alertStream.listen((task) {
        if (!mounted) return;
        
        final timeString = DateFormat('HH:mm').format(task.deadline);
        final message = "deadline '${task.title}' akan segera berakhir pada jam '$timeString'";

        ScaffoldMessenger.of(context).showMaterialBanner(
          MaterialBanner(
            content: Text(message),
            backgroundColor: const Color(0xFFFFF0F5),
            contentTextStyle: const TextStyle(color: Color(0xFF880E4F), fontWeight: FontWeight.bold),
            leading: const Icon(Icons.warning_amber_rounded, color: Color(0xFFF06292)),
            actions: [
              TextButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).hideCurrentMaterialBanner();
                },
                child: const Text('DISMISS', style: TextStyle(color: Color(0xFFF06292))),
              ),
            ],
          ),
        );

        // Auto hide after 10 seconds
        Future.delayed(const Duration(seconds: 10), () {
          if (mounted) {
            ScaffoldMessenger.of(context).hideCurrentMaterialBanner();
          }
        });
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('My Tasks 🌸'),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF0F5), Color(0xFFFCE4EC)],
          ),
        ),
        child: Column(
          children: [
            const SizedBox(height: 100), // Space for AppBar
            const _FilterButtons(),
            const SizedBox(height: 10),
            Expanded(
              child: Consumer<TaskProvider>(
                builder: (context, provider, child) {
                  final tasks = provider.tasks;
                  if (tasks.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.edit_note_rounded,
                              size: 80, color: Colors.pink.shade100),
                          const SizedBox(height: 16),
                          Text(
                            'No tasks yet!',
                            style: TextStyle(color: Colors.pink.shade300),
                          ),
                        ],
                      ),
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: tasks.length,
                    itemBuilder: (context, index) {
                      final task = tasks[index];
                      return _TaskItem(key: ValueKey(task.id), task: task);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFFF06292),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onPressed: () {
          showDialog(
            context: context,
            builder: (_) => const AddTaskDialog(),
          );
        },
        child: const Icon(Icons.add, size: 30),
      ),
    );
  }
}

class _FilterButtons extends StatelessWidget {
  const _FilterButtons();

  @override
  Widget build(BuildContext context) {
    return Consumer<TaskProvider>(
      builder: (context, provider, _) {
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _FilterChip(
                  label: 'All',
                  isSelected: provider.filter == 'All',
                  onTap: () => provider.setFilter('All')),
              _FilterChip(
                  label: 'Ongoing',
                  isSelected: provider.filter == 'Ongoing',
                  onTap: () => provider.setFilter('Ongoing')),
              _FilterChip(
                  label: 'Done',
                  isSelected: provider.filter == 'Done',
                  onTap: () => provider.setFilter('Done')),
            ],
          ),
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.symmetric(horizontal: 8),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF06292) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                  color: const Color(0xFFF06292).withOpacity(0.4),
                  blurRadius: 8,
                  offset: const Offset(0, 4))
            else
              BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2)),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : const Color(0xFF880E4F),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class _TaskItem extends StatelessWidget {
  final Task task;
  const _TaskItem({super.key, required this.task});

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('EEE, MMM d • HH:mm');
    final isOverdue = !task.isDone && task.deadline.isBefore(DateTime.now());

    return Dismissible(
      key: Key(task.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.red.shade100,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline, color: Colors.red, size: 30),
      ),
      confirmDismiss: (direction) async {
        return await showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: const Color(0xFFFFF0F5),
            title: const Text('Delete Task?',
                style: TextStyle(color: Color(0xFF880E4F))),
            content: const Text('This cannot be undone.'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel',
                      style: TextStyle(color: Colors.grey))),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade400,
                    foregroundColor: Colors.white),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Delete'),
              ),
            ],
          ),
        );
      },
      onDismissed: (direction) {
        Provider.of<TaskProvider>(context, listen: false).deleteTask(task);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
          border: isOverdue ? Border.all(color: Colors.red.shade200) : null,
        ),
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: GestureDetector(
            onTap: () {
              Provider.of<TaskProvider>(context, listen: false)
                  .toggleTaskStatus(task);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: task.isDone
                    ? const Color(0xFFF06292)
                    : Colors.pink.shade50,
                borderRadius: BorderRadius.circular(8),
                border: task.isDone
                    ? null
                    : Border.all(color: const Color(0xFFF06292), width: 2),
              ),
              child: task.isDone
                  ? const Icon(Icons.check, color: Colors.white, size: 18)
                  : null,
            ),
          ),
          title: Text(
            task.title,
            style: TextStyle(
              decoration: task.isDone ? TextDecoration.lineThrough : null,
              color: task.isDone ? Colors.grey : const Color(0xFF2C3E50),
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (task.description.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(task.description,
                    style: TextStyle(color: Colors.grey.shade600)),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.access_time_rounded,
                      size: 14,
                      color: isOverdue ? Colors.red : Colors.pink.shade300),
                  const SizedBox(width: 4),
                  Text(
                    dateFormat.format(task.deadline),
                    style: TextStyle(
                      color: isOverdue ? Colors.red : Colors.pink.shade300,
                      fontWeight: FontWeight.w500,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
          onTap: () {
            showDialog(
              context: context,
              builder: (_) => AddTaskDialog(task: task),
            );
          },
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline, color: Color(0xFFF06292)),
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: const Color(0xFFFFF0F5),
                  title: const Text('Delete Task?',
                      style: TextStyle(color: Color(0xFF880E4F))),
                  content: const Text('This cannot be undone.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancel',
                            style: TextStyle(color: Colors.grey))),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red.shade400,
                          foregroundColor: Colors.white),
                      onPressed: () {
                        Provider.of<TaskProvider>(context, listen: false)
                            .deleteTask(task);
                        Navigator.pop(ctx);
                      },
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

