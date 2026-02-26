import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../models/user_profile.dart';
import '../theme/app_theme.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  List<UserProfile>? _users;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await FirestoreService.getAllUsers();
      setState(() {
        _users = list;
        _error = null;
      });
    } catch (e) {
      setState(() {
        _users = null;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Admin'), backgroundColor: AppTheme.primary, foregroundColor: Colors.white),
        body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!), TextButton(onPressed: _load, child: const Text('Retry'))])),
      );
    }
    final users = _users ?? [];
    final independent = users.where((u) => u.dependencyCategory == 'Independent').length;
    final moderate = users.where((u) => u.dependencyCategory == 'Moderately Dependent').length;
    final high = users.where((u) => u.dependencyCategory == 'Highly Dependent').length;
    final noCategory = users.where((u) => u.dependencyCategory == null || u.dependencyCategory!.isEmpty).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin dashboard'),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await context.read<AuthService>().signOut();
              if (context.mounted) context.go('/login');
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total users', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey[600])),
                    Text('${users.length}', style: Theme.of(context).textTheme.headlineMedium),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Dependency distribution', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Card(
                    color: AppTheme.success.withValues(alpha: 0.1),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text('$independent', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppTheme.success)),
                          const Text('Independent', style: TextStyle(fontSize: 12), textAlign: TextAlign.center),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Card(
                    color: Colors.orange.withValues(alpha: 0.1),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text('$moderate', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.orange)),
                          const Text('Moderate', style: TextStyle(fontSize: 12), textAlign: TextAlign.center),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Card(
                    color: AppTheme.error.withValues(alpha: 0.1),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text('$high', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppTheme.error)),
                          const Text('High', style: TextStyle(fontSize: 12), textAlign: TextAlign.center),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (noCategory > 0)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Not assessed: $noCategory', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey[600])),
              ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => context.push('/admin/users'),
              icon: const Icon(Icons.people),
              label: const Text('View all users'),
              style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
            ),
          ],
        ),
      ),
    );
  }
}
