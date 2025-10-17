// Gym Workout Planner - FitPlanner
// Single-file Flutter app example (lib/main.dart)
// Data stored offline using SharedPreferences as JSON.
// Instructions:
// 1) Create a new Flutter project: `flutter create fit_planner`
// 2) Replace lib/main.dart with this file.
// 3) Add dependency to pubspec.yaml (see snippet below) and run `flutter pub get`.
// 4) Run: `flutter run`.

/* ---------- pubspec.yaml (add these dependencies) ----------

dependencies:
  flutter:
    sdk: flutter
  shared_preferences: ^2.3.1

------------------------------------------------------------ */

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(FitPlannerApp());
}

class FitPlannerApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FitPlanner',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Color(0xFF071023),
        primaryColor: Color(0xFF00D4FF),
        colorScheme: ColorScheme.dark(primary: Color(0xFF00D4FF), secondary: Color(0xFF00E676)),
        appBarTheme: AppBarTheme(backgroundColor: Colors.transparent, elevation: 0),
        cardColor: Color(0xFF0E1722),
      ),
      home: HomeScreen(),
    );
  }
}

// ---------- Models ----------
class Exercise {
  String id;
  String name;
  int sets;
  int reps;
  double weight; // kg

  Exercise({required this.id, required this.name, required this.sets, required this.reps, required this.weight});

  factory Exercise.fromJson(Map<String, dynamic> j) => Exercise(
    id: j['id'],
    name: j['name'],
    sets: j['sets'],
    reps: j['reps'],
    weight: (j['weight'] as num).toDouble(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'sets': sets,
    'reps': reps,
    'weight': weight,
  };
}

class Workout {
  String id;
  String title;
  DateTime date; // planned/completed date
  List<Exercise> exercises;

  Workout({required this.id, required this.title, required this.date, required this.exercises});

  factory Workout.fromJson(Map<String, dynamic> j) => Workout(
    id: j['id'],
    title: j['title'],
    date: DateTime.parse(j['date']),
    exercises: (j['exercises'] as List<dynamic>).map((e) => Exercise.fromJson(e)).toList(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'date': date.toIso8601String(),
    'exercises': exercises.map((e) => e.toJson()).toList(),
  };
}

// ---------- Storage Service ----------
class StorageService {
  static const String keyWorkouts = 'workouts_v1';

  Future<SharedPreferences> _prefs() async => await SharedPreferences.getInstance();

  Future<List<Workout>> loadWorkouts() async {
    final p = await _prefs();
    final raw = p.getString(keyWorkouts);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((j) => Workout.fromJson(j)).toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> saveWorkouts(List<Workout> workouts) async {
    final p = await _prefs();
    final encoded = jsonEncode(workouts.map((w) => w.toJson()).toList());
    await p.setString(keyWorkouts, encoded);
  }

  Future<void> clearAll() async {
    final p = await _prefs();
    await p.remove(keyWorkouts);
  }
}

// ---------- UI Screens ----------
class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final StorageService storage = StorageService();
  List<Workout> workouts = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    workouts = await storage.loadWorkouts();
    // sort by date descending
    workouts.sort((a, b) => b.date.compareTo(a.date));
    setState(() => loading = false);
  }

  Future<void> _addWorkout() async {
    final res = await Navigator.push(context, MaterialPageRoute(builder: (_) => WorkoutEditor()));
    if (res == true) await _load();
  }

  Future<void> _editWorkout(Workout w) async {
    final res = await Navigator.push(context, MaterialPageRoute(builder: (_) => WorkoutEditor(workout: w)));
    if (res == true) await _load();
  }

  Future<void> _deleteWorkout(Workout w) async {
    final confirmed = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
      title: Text('Delete workout?'),
      content: Text('This will remove the workout permanently.'),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: Text('Cancel')), TextButton(onPressed: () => Navigator.pop(context, true), child: Text('Delete'))],
    ));
    if (confirmed == true) {
      workouts.removeWhere((e) => e.id == w.id);
      await storage.saveWorkouts(workouts);
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('FitPlanner'),
        actions: [
          IconButton(icon: Icon(Icons.bar_chart), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StatsScreen(workouts: workouts)))),
          IconButton(icon: Icon(Icons.delete_forever), onPressed: () async {
            final c = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
              title: Text('Clear all?'),
              content: Text('Remove all saved workouts?'),
              actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: Text('Cancel')), TextButton(onPressed: () => Navigator.pop(context, true), child: Text('Clear'))],
            ));
            if (c == true) {
              await storage.clearAll();
              await _load();
            }
          })
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addWorkout,
        icon: Icon(Icons.add),
        label: Text('Add Workout'),
      ),
      body: loading ? Center(child: CircularProgressIndicator()) : workouts.isEmpty ? _emptyView() : RefreshIndicator(
        onRefresh: _load,
        child: ListView.builder(
          padding: EdgeInsets.all(12),
          itemCount: workouts.length,
          itemBuilder: (context, idx) {
            final w = workouts[idx];
            return WorkoutCard(
              workout: w,
              onEdit: () => _editWorkout(w),
              onDelete: () => _deleteWorkout(w),
            );
          },
        ),
      ),
    );
  }

  Widget _emptyView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.fitness_center, size: 80, color: Colors.white24),
            SizedBox(height: 16),
            Text('No workouts yet', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text('Tap "Add Workout" to create your first plan.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60)),
          ],
        ),
      ),
    );
  }
}

class WorkoutCard extends StatelessWidget {
  final Workout workout;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  WorkoutCard({required this.workout, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final dateStr = '${workout.date.year}-${workout.date.month.toString().padLeft(2,'0')}-${workout.date.day.toString().padLeft(2,'0')}';
    return Card(
      margin: EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(workout.title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text(dateStr, style: TextStyle(color: Colors.white60)),
              ],
            ),
            SizedBox(height: 8),
            Column(
              children: workout.exercises.map((ex) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(ex.name),
                subtitle: Text('${ex.sets} sets × ${ex.reps} reps • ${ex.weight} kg'),
                trailing: Icon(Icons.chevron_right),
              )).toList(),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(onPressed: onEdit, icon: Icon(Icons.edit), label: Text('Edit')),
                SizedBox(width: 8),
                TextButton.icon(onPressed: onDelete, icon: Icon(Icons.delete), label: Text('Delete', style: TextStyle(color: Colors.redAccent)), style: TextButton.styleFrom(foregroundColor: Colors.redAccent)),
              ],
            )
          ],
        ),
      ),
    );
  }
}

// ---------- Editor Screen ----------
class WorkoutEditor extends StatefulWidget {
  final Workout? workout;
  WorkoutEditor({this.workout});

  @override
  _WorkoutEditorState createState() => _WorkoutEditorState();
}

class _WorkoutEditorState extends State<WorkoutEditor> {
  final _titleCtl = TextEditingController();
  DateTime _date = DateTime.now();
  List<Exercise> exercises = [];
  final StorageService storage = StorageService();
  bool saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.workout != null) {
      _titleCtl.text = widget.workout!.title;
      _date = widget.workout!.date;
      exercises = widget.workout!.exercises.map((e) => Exercise(id: e.id, name: e.name, sets: e.sets, reps: e.reps, weight: e.weight)).toList();
    }
  }

  @override
  void dispose() {
    _titleCtl.dispose();
    super.dispose();
  }

  void _addExerciseDialog() {
    final nameCtl = TextEditingController();
    final setsCtl = TextEditingController(text: '3');
    final repsCtl = TextEditingController(text: '8');
    final weightCtl = TextEditingController(text: '20');

    showDialog(context: context, builder: (_) => AlertDialog(
      title: Text('Add Exercise'),
      content: SingleChildScrollView(
        child: Column(
          children: [
            TextField(controller: nameCtl, decoration: InputDecoration(labelText: 'Exercise name')),
            TextField(controller: setsCtl, decoration: InputDecoration(labelText: 'Sets'), keyboardType: TextInputType.number),
            TextField(controller: repsCtl, decoration: InputDecoration(labelText: 'Reps'), keyboardType: TextInputType.number),
            TextField(controller: weightCtl, decoration: InputDecoration(labelText: 'Weight (kg)'), keyboardType: TextInputType.number),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel')),
        TextButton(onPressed: () {
          final name = nameCtl.text.trim();
          final sets = int.tryParse(setsCtl.text) ?? 0;
          final reps = int.tryParse(repsCtl.text) ?? 0;
          final weight = double.tryParse(weightCtl.text) ?? 0.0;
          if (name.isEmpty || sets <= 0) return;
          final ex = Exercise(id: DateTime.now().millisecondsSinceEpoch.toString(), name: name, sets: sets, reps: reps, weight: weight);
          setState(() => exercises.add(ex));
          Navigator.pop(context);
        }, child: Text('Add')),
      ],
    ));
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2000), lastDate: DateTime(2100));
    if (d != null) setState(() => _date = d);
  }

  Future<void> _save() async {
    if (_titleCtl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Please enter a title')));
      return;
    }
    setState(() => saving = true);
    final all = await storage.loadWorkouts();
    if (widget.workout != null) {
      // update existing
      final idx = all.indexWhere((w) => w.id == widget.workout!.id);
      if (idx != -1) {
        all[idx] = Workout(id: widget.workout!.id, title: _titleCtl.text.trim(), date: _date, exercises: exercises);
      }
    } else {
      final id = DateTime.now().millisecondsSinceEpoch.toString();
      all.add(Workout(id: id, title: _titleCtl.text.trim(), date: _date, exercises: exercises));
    }
    await storage.saveWorkouts(all);
    setState(() => saving = false);
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.workout == null ? 'New Workout' : 'Edit Workout')),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(controller: _titleCtl, decoration: InputDecoration(labelText: 'Workout title')),
            SizedBox(height: 8),
            Row(
              children: [
                Text('Date: ${_date.year}-${_date.month.toString().padLeft(2,'0')}-${_date.day.toString().padLeft(2,'0')}', style: TextStyle(color: Colors.white70)),
                Spacer(),
                TextButton.icon(onPressed: _pickDate, icon: Icon(Icons.calendar_today), label: Text('Pick')),
              ],
            ),
            SizedBox(height: 8),
            Expanded(
              child: exercises.isEmpty ? Center(child: Text('No exercises yet', style: TextStyle(color: Colors.white54))) : ListView.builder(
                itemCount: exercises.length,
                itemBuilder: (context, idx) {
                  final ex = exercises[idx];
                  return ListTile(
                    title: Text(ex.name),
                    subtitle: Text('${ex.sets} sets × ${ex.reps} reps • ${ex.weight} kg'),
                    trailing: IconButton(icon: Icon(Icons.delete), onPressed: () => setState(() => exercises.removeAt(idx))),
                  );
                },
              ),
            ),
            Row(
              children: [
                ElevatedButton.icon(onPressed: _addExerciseDialog, icon: Icon(Icons.add), label: Text('Add Exercise')),
                SizedBox(width: 8),
                Spacer(),
                ElevatedButton(onPressed: saving ? null : _save, child: saving ? CircularProgressIndicator(color: Colors.white) : Text('Save')),
              ],
            )
          ],
        ),
      ),
    );
  }
}

// ---------- Stats Screen ----------
class StatsScreen extends StatelessWidget {
  final List<Workout> workouts;
  StatsScreen({required this.workouts});

  @override
  Widget build(BuildContext context) {
    // Simple stats: total workouts, total exercises, most common exercise
    final totalWorkouts = workouts.length;
    int totalExercises = 0;
    final Map<String, int> freq = {};
    for (var w in workouts) {
      for (var e in w.exercises) {
        totalExercises++;
        freq[e.name] = (freq[e.name] ?? 0) + 1;
      }
    }
    final mostCommon = freq.isEmpty ? '-' : freq.entries.reduce((a, b) => a.value > b.value ? a : b).key;

    return Scaffold(
      appBar: AppBar(title: Text('Stats')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: ListTile(
                leading: Icon(Icons.fitness_center),
                title: Text('Total workouts'),
                trailing: Text('$totalWorkouts'),
              ),
            ),
            SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: Icon(Icons.list),
                title: Text('Total exercises logged'),
                trailing: Text('$totalExercises'),
              ),
            ),
            SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: Icon(Icons.star),
                title: Text('Most common exercise'),
                trailing: Text(mostCommon),
              ),
            ),
            SizedBox(height: 16),
            Text('Recent workouts', style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Expanded(
              child: workouts.isEmpty ? Center(child: Text('No data', style: TextStyle(color: Colors.white54))) : ListView.builder(
                itemCount: workouts.length,
                itemBuilder: (context, idx) {
                  final w = workouts[idx];
                  return ListTile(
                    title: Text(w.title),
                    subtitle: Text('${w.exercises.length} exercises • ${w.date.year}-${w.date.month}-${w.date.day}'),
                  );
                },
              ),
            )
          ],
        ),
      ),
    );
  }
}


