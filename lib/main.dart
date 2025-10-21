import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final mode = prefs.getString('theme_mode') ?? 'system';
    setState(() {
      _themeMode = {
            'light': ThemeMode.light,
            'dark': ThemeMode.dark,
            'system': ThemeMode.system
          }[mode] ??
          ThemeMode.system;
    });
  }

  Future<void> _setThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme_mode', {
      ThemeMode.light: 'light',
      ThemeMode.dark: 'dark',
      ThemeMode.system: 'system',
    }[mode]!);
    setState(() => _themeMode = mode);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Task List',
      themeMode: _themeMode,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: TaskListScreen(
        themeMode: _themeMode,
        onToggleTheme: () {
          final next = _themeMode == ThemeMode.light
              ? ThemeMode.dark
              : _themeMode == ThemeMode.dark
                  ? ThemeMode.system
                  : ThemeMode.light;
          _setThemeMode(next);
        },
      ),
    );
  }
}

class Task {
  final String id;
  final String name;
  final bool completed;

  Task({
    required this.id,
    required this.name,
    this.completed = false,
  });

  Task copyWith({String? id, String? name, bool? completed}) {
    return Task(
      id: id ?? this.id,
      name: name ?? this.name,
      completed: completed ?? this.completed,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'completed': completed,
      };

  static Task fromJson(Map<String, dynamic> map) {
    return Task(
      id: map['id'] as String,
      name: map['name'] as String,
      completed: map['completed'] as bool? ?? false,
    );
  }
}

class TaskListScreen extends StatefulWidget {
  final ThemeMode themeMode;
  final VoidCallback onToggleTheme;
  const TaskListScreen({
    super.key,
    required this.themeMode,
    required this.onToggleTheme,
  });

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  final TextEditingController _textController = TextEditingController();
  List<Task> _tasks = [];

  @override
  void initState() {
    super.initState();
    _loadFromStorage();
  }

  Future<void> _loadFromStorage() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('tasks');
    if (raw != null) {
      final decoded = jsonDecode(raw) as List<dynamic>;
      _tasks = decoded.map((e) => Task.fromJson(e as Map<String, dynamic>)).toList();
      setState(() {});
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('tasks', jsonEncode(_tasks.map((t) => t.toJson()).toList()));
  }

  void _addTask() {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _tasks.add(Task(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: text,
      ));
      _textController.clear();
    });
    _persist();
  }

  void _toggleComplete(Task task, bool? value) {
    setState(() {
      _tasks = _tasks
          .map((t) => t.id == task.id ? t.copyWith(completed: value ?? false) : t)
          .toList();
    });
    _persist();
  }

  void _deleteTask(Task task) {
    setState(() {
      _tasks.removeWhere((t) => t.id == task.id);
    });
    _persist();
  }

  String _themeLabel() {
    switch (widget.themeMode) {
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
      case ThemeMode.system:
        return 'System';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Task List'),
        actions: [
          IconButton(
            tooltip: 'Theme: Toggle (${_themeLabel()})',
            onPressed: widget.onToggleTheme,
            icon: const Icon(Icons.brightness_6_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          // Task List Area (empty if no tasks)
          Expanded(
            child: ListView.separated(
              itemCount: _tasks.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final task = _tasks[index];
                return ListTile(
                  leading: Checkbox(
                    value: task.completed,
                    onChanged: (v) => _toggleComplete(task, v),
                  ),
                  title: Text(
                    task.name,
                    style: TextStyle(
                      decoration:
                          task.completed ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  trailing: IconButton(
                    tooltip: 'Delete',
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () => _deleteTask(task),
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1),
          // Bottom Add Task section
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _textController,
                    onSubmitted: (_) => _addTask(),
                    decoration: const InputDecoration(
                      labelText: 'Task name',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: _addTask,
                  icon: const Icon(Icons.add_circle_outline),
                  label: const Text('Add'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
