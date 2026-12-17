import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import '../authentication/login_screen.dart';
import 'manage_questions_screen.dart';
import 'manage_tests_screen.dart';
import 'question_upload_screen.dart';
import 'test_editor_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      final admin = context.read<AdminProvider>();
      admin.syncUser(auth.user);
      if (auth.isAdmin) {
        admin.loadDashboard();
      }
    });
  }

  Future<void> _logout() async {
    await context.read<AuthProvider>().signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final admin = context.watch<AdminProvider>();
    final colors = Theme.of(context).colorScheme;

    if (!auth.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Access Denied')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline, size: 48, color: colors.error),
                const SizedBox(height: 12),
                const Text('Administrator privileges are required to view this screen.'),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _logout,
                  child: const Text('Return to Login'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final stats = admin.statistics;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Test Management'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => admin.loadDashboard(),
          ),
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded),
            onPressed: _logout,
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => admin.loadDashboard(),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (admin.errorMessage != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.errorContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    admin.errorMessage!,
                    style: TextStyle(color: colors.onErrorContainer),
                  ),
                ),

              // Admin Profile Banner
              Container(
                decoration: BoxDecoration(
                  gradient: AppTheme.heroGradient,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  leading: CircleAvatar(
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    child: const Icon(Icons.admin_panel_settings, color: Colors.white),
                  ),
                  title: Text(
                    auth.user?.displayName ?? 'Administrator',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${auth.user?.email ?? ''} · Role: ADMIN',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.88)),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Live Statistics Grid
              Text(
                'Assessment Overview',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 10),
              if (admin.isLoading && stats == null)
                const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
              else
                GridView.count(
                  crossAxisCount: MediaQuery.of(context).size.width > 600 ? 3 : 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.32,
                  children: [
                    _StatCard(label: 'Total Tests', value: '${stats?.totalTests ?? 0}', icon: Icons.quiz_outlined, accent: AppTheme.primaryIndigo),
                    _StatCard(label: 'Published', value: '${stats?.publishedTests ?? 0}', icon: Icons.public_rounded, accent: AppTheme.emeraldSuccess),
                    _StatCard(label: 'Drafts', value: '${stats?.draftTests ?? 0}', icon: Icons.edit_note_rounded, accent: AppTheme.warmAmber),
                    _StatCard(label: 'Archived', value: '${stats?.archivedTests ?? 0}', icon: Icons.archive_outlined, accent: AppTheme.slateMuted),
                    _StatCard(label: 'Total Questions', value: '${stats?.totalQuestions ?? 0}', icon: Icons.help_outline_rounded, accent: AppTheme.secondaryTeal),
                    _StatCard(label: 'Total Attempts', value: '${stats?.totalAssessmentAttempts ?? 0}', icon: Icons.people_outline_rounded, accent: const Color(0xFF7C3AED)),
                  ],
                ),
              const SizedBox(height: 20),

              // Navigation Actions
              Text(
                'Management Tools',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 10),
              _NavTile(
                icon: Icons.add_circle_outline_rounded,
                title: 'Create New Test',
                subtitle: 'Configure title, category, instructions, and selection mode',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const TestEditorScreen()),
                ),
              ),
              _NavTile(
                icon: Icons.library_books_outlined,
                title: 'Manage Tests',
                subtitle: 'Edit, preview, publish, unpublish, or archive tests',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ManageTestsScreen()),
                ),
              ),
              _NavTile(
                icon: Icons.upload_file_rounded,
                title: 'Upload Question Bank',
                subtitle: 'Import & validate CSV, Excel (.xlsx), or JSON files',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const QuestionUploadScreen()),
                ),
              ),
              _NavTile(
                icon: Icons.list_alt_rounded,
                title: 'Manage Questions',
                subtitle: 'Search, filter, add, edit, reorder, or move questions',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ManageQuestionsScreen()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: accent, size: 20),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F172A),
                        ),
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF334155),
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _NavTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}
