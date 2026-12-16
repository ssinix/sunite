import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sunite/providers/auth_provider.dart';
import 'package:sunite/screens/home/home_categories.dart';
import 'package:sunite/screens/home/home_posts.dart';
import 'package:sunite/utils/app_spacing.dart';

// 4. Home
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final name = context.watch<AuthProvider>().user?.name ?? '';
    final firstName = name.trim().split(' ').first;
    final greeting = firstName.isEmpty
        ? 'What are you looking for?'
        : 'Hi $firstName, what are you looking for?';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'SUnite',
          style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      body: Padding(
        padding: AppSpacing.screenPadding.copyWith(bottom: 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1) Greeting
            Text(
              greeting,
              style: text.bodyLarge?.copyWith(color: Colors.grey.shade700),
            ),
            const SizedBox(height: AppSpacing.md),

            // 2) The 4 category buttons -> Board (in home_categories.dart)
            const HomeCategoryGrid(),
            const SizedBox(height: AppSpacing.lg),

            // 3) Section title
            Text(
              'LATEST POSTS',
              style: text.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            // 4) Post cards -> Post detail (in home_posts.dart)
            //    Only this part scrolls
            const Expanded(
              child: HomeLatestPosts(),
            ),
          ],
        ),
      ),

      // + button -> New Post (in create_post.dart)
      floatingActionButton: FloatingActionButton(
        onPressed: () => openCreatePost(context),
        child: const Icon(Icons.add),
      ),
    );
  }
}