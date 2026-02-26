import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/firestore_service.dart';
import '../models/user_profile.dart';
import '../theme/app_theme.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  List<UserProfile>? _users;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await FirestoreService.getAllUsers();
    setState(() => _users = list);
  }

  @override
  Widget build(BuildContext context) {
    final users = _users ?? [];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Users'),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: users.isEmpty
          ? const Center(child: Text('No users yet'))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                itemCount: users.length,
                itemBuilder: (context, i) {
                  final u = users[i];
                  return Card(
                    child: ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.person)),
                      title: Text(u.name),
                      subtitle: Text('${u.email} • Age ${u.age}'),
                      trailing: u.dependencyCategory != null
                          ? Chip(
                              label: Text(u.dependencyCategory!, style: const TextStyle(fontSize: 12)),
                              padding: EdgeInsets.zero,
                            )
                          : const Text('Not assessed', style: TextStyle(color: Colors.grey, fontSize: 12)),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
