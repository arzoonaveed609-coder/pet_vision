
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:pet_vision/theme/petvision_theme.dart';
import 'package:pet_vision/providers/auth_provider.dart' as pv_auth;

// ==================================================
// ROLE NAMES
// ==================================================

const roleNames = {
  'pet_owner': 'Pet Owner',
  'veterinarian': 'Veterinarian',
  'service_provider': 'Pet Service Provider',
  'admin': 'Administrator',
};

// ==================================================
// ROLE SCAFFOLD
// ==================================================

class RoleScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<String> destinations;
  final List<Widget> children;

  // Other dashboards keep the welcome header by default.
  final bool showWelcomeHeader;

  const RoleScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.destinations,
    required this.children,
    this.showWelcomeHeader = true,
  });

  @override
  Widget build(BuildContext context) {
    final canGoBack = Navigator.of(context).canPop();

    return PopScope(
      canPop: true,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: canGoBack
              ? IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              Navigator.of(context).maybePop();
            },
          )
              : null,
          title: Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'Sign out',
              onPressed: () async {
                final shouldLogout = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) {
                    return AlertDialog(
                      title: const Text('Sign out'),
                      content: const Text(
                        'Are you sure you want to sign out?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () {
                            Navigator.pop(dialogContext, false);
                          },
                          child: const Text('Cancel'),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.pop(dialogContext, true);
                          },
                          child: const Text('Sign out'),
                        ),
                      ],
                    );
                  },
                );

                if (shouldLogout == true && context.mounted) {
                  await context
                      .read<pv_auth.AuthProvider>()
                      .signOut();
                }
              },
              icon: const Icon(Icons.logout),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            if (showWelcomeHeader) ...[
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF8769DA),
                      Color(0xFF5E43AE),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  children: [
                    Icon(
                      icon,
                      color: Colors.white,
                      size: 38,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            subtitle,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'Smart Care. Healthy Paws.',
                            style: TextStyle(
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
            ],
            ...children,
          ],
        ),
      ),
    );
  }
}

// ==================================================
// VERIFICATION BANNER
// ==================================================

class VerificationBanner extends StatelessWidget {
  final bool approved;
  final String role;
  final bool compact;

  const VerificationBanner({
    super.key,
    required this.approved,
    required this.role,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = approved ? Colors.green : Colors.orange;
    final label = approved
        ? '$role verified'
        : 'Verification pending';

    if (compact) {
      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: color.withValues(alpha: 0.30),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              approved
                  ? Icons.verified
                  : Icons.hourglass_top,
              color: color,
              size: 20,
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Card(
      child: ListTile(
        leading: Icon(
          approved
              ? Icons.verified
              : Icons.hourglass_top,
          color: color,
        ),
        title: Text(label),
        subtitle: Text(
          approved
              ? 'You can now manage requests.'
              : 'Admin approval is required before accepting requests.',
        ),
      ),
    );
  }
}

// ==================================================
// SECTION TITLE
// ==================================================

class SectionTitle extends StatelessWidget {
  final String title;

  const SectionTitle(
      this.title, {
        super.key,
      });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        2,
        18,
        2,
        8,
      ),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: pvInk,
        ),
      ),
    );
  }
}

// ==================================================
// INFORMATION CARD
// ==================================================

class InfoCard extends StatelessWidget {
  final Map<String, dynamic> items;

  const InfoCard({
    super.key,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: items.entries.map((e) {
            return Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 5,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      e.key,
                      style: const TextStyle(
                        color: Colors.black54,
                      ),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      '${e.value}',
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

// ==================================================
// MESSAGE PAGE
// ==================================================

class MessagePage extends StatelessWidget {
  final String title;
  final String message;

  const MessagePage({
    super.key,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.of(context).maybePop();
          },
        ),
        title: Text(title),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            message,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
