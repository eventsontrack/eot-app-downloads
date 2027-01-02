import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/eot_auth.dart';
import '../data/eot_account_api.dart';
import '../ui/theme.dart';
import '../widgets/content_frame.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.user,
    required this.authBusy,
    required this.onSignIn,
    required this.onSignOut,
    required this.accountSnapshot,
    required this.accountSyncing,
  });

  final EotAuthUser? user;
  final bool authBusy;
  final Future<void> Function() onSignIn;
  final Future<void> Function() onSignOut;
  final EotAccountSnapshot? accountSnapshot;
  final bool accountSyncing;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final cloudConnected = user != null && accountSnapshot != null;
    final pointsLinked = accountSnapshot?.points['linked'] == true;
    return EotContentFrame(
      child: ListView(
        key: const PageStorageKey('profile-list'),
        padding: const EdgeInsets.fromLTRB(20, 26, 20, 34),
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
            builder: (context, value, child) => Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, 12 * (1 - value)),
                child: child,
              ),
            ),
            child: _ProfileHero(user: user, cloudConnected: cloudConnected),
          ),
          const SizedBox(height: 16),
          _AccountAccessCard(
            user: user,
            busy: authBusy,
            onSignIn: onSignIn,
            onSignOut: onSignOut,
          ),
          const SizedBox(height: 23),
          const _SectionHeading(eyebrow: 'YOUR EOT DATA', title: 'What is connected'),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth >= 590
                  ? (constraints.maxWidth - 10) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  SizedBox(
                    width: width,
                    child: const _CapabilityCard(
                      icon: Icons.event_available_rounded,
                      title: 'Events, artists and tours',
                      detail: 'Live from the shared EOT cloud. New event details and tour stops refresh automatically.',
                      status: 'Live from EOT cloud',
                      ready: true,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: const _CapabilityCard(
                      icon: Icons.emoji_events_rounded,
                      title: 'Public weekly leaderboard',
                      detail: 'Published weekly rankings and winners are fetched from the EOT service.',
                      status: 'Live from EOT cloud',
                      ready: true,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _CapabilityCard(
                      icon: Icons.account_circle_rounded,
                      title: 'Personal profile and points',
                      detail: user == null
                          ? 'Sign in with your existing EOT account to access your private profile and achievement settings.'
                          : accountSyncing
                              ? 'Connecting your verified account to the shared EOT database.'
                              : !cloudConnected
                                  ? 'Your account is signed in, but the shared profile service could not be reached yet.'
                                  : pointsLinked
                                      ? 'Your profile and achievement settings are connected. Your existing EOT participant record is linked for points.'
                                      : 'Your profile and achievement settings are connected. Points will appear after your existing EOT participant record is linked.',
                      status: user == null
                          ? 'Sign-in required'
                          : accountSyncing
                              ? 'Syncing account'
                              : !cloudConnected
                                  ? 'Account sync unavailable'
                                  : pointsLinked
                                      ? 'Profile and points connected'
                                      : 'Profile connected · points link pending',
                      ready: cloudConnected,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _CapabilityCard(
                      icon: Icons.bookmark_rounded,
                      title: 'Saved events and artist follows',
                      detail: user == null
                          ? 'When signed out, Saved events and artist follows stay on this device. Sign in to sync them to your EOT account.'
                          : accountSyncing
                              ? 'Loading Saved events and followed artists from your EOT account.'
                              : cloudConnected
                                  ? 'Saved events and followed artists are now stored against your verified EOT account in the shared Cloudflare database.'
                                  : 'The account session is active, but the account data service is not responding.',
                      status: user == null
                          ? 'Stored on this device'
                          : accountSyncing
                              ? 'Syncing account'
                              : cloudConnected
                                  ? 'Synced to EOT cloud'
                                  : 'Account sync unavailable',
                      ready: cloudConnected,
                    ),
                  ),
                ],
              );
            },
          ),
          const _PrivacyCard(),
          const SizedBox(height: 12),
          const _NativeExperienceCard(),
        ],
      ),
    );
  }
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({required this.user, required this.cloudConnected});

  final EotAuthUser? user;
  final bool cloudConnected;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF30203F), Color(0xFF17111F), Color(0xFF100D16)],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFF59416F)),
          boxShadow: const [
            BoxShadow(color: Color(0x332A183C), blurRadius: 28, offset: Offset(0, 12)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: const Color(0x332A1D3B),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0x777D5AA4)),
                  ),
                  child: const Icon(Icons.person_outline_rounded, color: EotTheme.purple, size: 25),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('YOUR EOT SPACE', style: TextStyle(color: EotTheme.purple, fontSize: 9, letterSpacing: 1.8, fontWeight: FontWeight.w900)),
                      SizedBox(height: 4),
                      Text('Profile', style: TextStyle(fontSize: 25, letterSpacing: -.7, fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
                const _StatusPill(label: user == null ? 'SIGN-IN AVAILABLE' : 'SECURE SESSION ACTIVE'),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              user == null
                  ? 'Your EOT experience, connected.'
                  : 'Welcome back, ${user!.displayName.isEmpty ? 'EOT Member' : user!.displayName}.',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 20, height: 1.16, fontWeight: FontWeight.w800, letterSpacing: -.35),
            ),
            const SizedBox(height: 8),
            Text(
              user == null
                  ? 'The shared event catalogue and public leaderboard are live. Sign in with your existing EOT account to establish a verified native session.'
                  : cloudConnected
                  ? 'Your existing EOT account is securely signed in. Saved events, followed artists and your account profile are connected to the shared EOT cloud.'
                  : 'Your existing EOT account is securely signed in. The app is reconnecting to the shared account data service.',
              style: const TextStyle(color: EotTheme.muted, fontSize: 12, height: 1.55),
            ),
          ],
        ),
      );
}

class _AccountAccessCard extends StatefulWidget {
  const _AccountAccessCard({
    required this.user,
    required this.busy,
    required this.onSignIn,
    required this.onSignOut,
  });

  final EotAuthUser? user;
  final bool busy;
  final Future<void> Function() onSignIn;
  final Future<void> Function() onSignOut;

  @override
  State<_AccountAccessCard> createState() => _AccountAccessCardState();
}

class _AccountAccessCardState extends State<_AccountAccessCard> {
  Future<void> _openLegalPage(String path) async {
    await launchUrl(
      Uri.parse('https://events-on-track.floot.app/$path'),
      mode: LaunchMode.externalApplication,
    );
  }

  Future<void> _startSignIn() async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        var checked = false;
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            backgroundColor: EotTheme.panel,
            title: const Text('Continue with your EOT account?'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Google sign-in will open in your browser. EOT will use its existing account service to verify your identity and create a secure app session.',
                  style: TextStyle(color: EotTheme.muted, fontSize: 12, height: 1.5),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    TextButton(
                      onPressed: () => _openLegalPage('terms-and-conditions'),
                      child: const Text('Terms and Conditions'),
                    ),
                    TextButton(
                      onPressed: () => _openLegalPage('privacy-policy'),
                      child: const Text('Privacy Policy'),
                    ),
                  ],
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: checked,
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: EotTheme.purple,
                  onChanged: (value) => setDialogState(() => checked = value ?? false),
                  title: const Text(
                    'I have read and agree to the Terms and Privacy Policy.',
                    style: TextStyle(fontSize: 11, height: 1.4),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: checked ? () => Navigator.of(dialogContext).pop(true) : null,
                child: const Text('Continue'),
              ),
            ],
          ),
        );
      },
    );
    if (accepted != true || !mounted) return;
    await widget.onSignIn();
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: EotTheme.panel,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: EotTheme.border),
        ),
        child: widget.user == null
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.account_circle_outlined, color: EotTheme.purple, size: 22),
                      SizedBox(width: 9),
                      Expanded(
                        child: Text('Your EOT account', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                      ),
                      _StatusPill(label: 'NOT SIGNED IN'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Use the same EOT account you already use on the website. Your password and Google credentials stay with the provider; the app stores only its secure session in the platform credential store.',
                    style: TextStyle(color: EotTheme.muted, fontSize: 11, height: 1.5),
                  ),
                  const SizedBox(height: 13),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: widget.busy ? null : _startSignIn,
                      icon: widget.busy
                          ? const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.login_rounded),
                      label: Text(widget.busy ? 'Connecting to EOT…' : 'Continue with Google'),
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  CircleAvatar(
                    radius: 23,
                    backgroundColor: EotTheme.raised,
                    backgroundImage: widget.user!.avatarUrl?.startsWith('https://') == true
                        ? NetworkImage(widget.user!.avatarUrl!)
                        : null,
                    child: widget.user!.avatarUrl?.startsWith('https://') == true
                        ? null
                        : const Icon(Icons.person_rounded, color: EotTheme.purple),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.user!.displayName.isEmpty ? 'EOT Member' : widget.user!.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          widget.user!.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: EotTheme.muted, fontSize: 10),
                        ),
                        const SizedBox(height: 5),
                        const Text('Verified EOT session active', style: TextStyle(color: EotTheme.purple, fontSize: 9, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Sign out',
                    onPressed: widget.busy ? null : widget.onSignOut,
                    icon: const Icon(Icons.logout_rounded),
                    color: EotTheme.silver,
                  ),
                ],
              ),
      );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0x332A1D3B),
          border: Border.all(color: const Color(0x777D5AA4)),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          label,
          style: const TextStyle(color: EotTheme.purple, fontSize: 8, letterSpacing: .7, fontWeight: FontWeight.w900),
        ),
      );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.eyebrow, required this.title});
  final String eyebrow, title;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(eyebrow, style: const TextStyle(color: EotTheme.purple, fontSize: 9, letterSpacing: 1.5, fontWeight: FontWeight.w900)),
          const SizedBox(height: 5),
          Text(title, style: const TextStyle(fontSize: 20, letterSpacing: -.5, fontWeight: FontWeight.w800)),
        ],
      );
}

class _CapabilityCard extends StatelessWidget {
  const _CapabilityCard({
    required this.icon,
    required this.title,
    required this.detail,
    required this.status,
    required this.ready,
  });

  final IconData icon;
  final String title, detail, status;
  final bool ready;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 148),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: EotTheme.panel,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: EotTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: EotTheme.purple, size: 20),
                const Spacer(),
                Icon(
                  ready ? Icons.check_circle_rounded : Icons.lock_outline_rounded,
                  color: ready ? EotTheme.purple : EotTheme.muted,
                  size: 15,
                ),
              ],
            ),
            const SizedBox(height: 11),
            Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(detail, style: const TextStyle(color: EotTheme.muted, fontSize: 10, height: 1.45)),
            const SizedBox(height: 11),
            Text(
              status,
              style: TextStyle(
                color: ready ? EotTheme.purple : EotTheme.muted,
                fontSize: 9,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );
}

class _PrivacyCard extends StatelessWidget {
  const _PrivacyCard();

  @override
  Widget build(BuildContext context) => const _InfoCard(
        icon: Icons.shield_outlined,
        title: 'Privacy and account safety',
        body: 'No admin secret is stored in the app. Personal profile and points will only be read or changed through a verified EOT account session.',
      );
}

class _NativeExperienceCard extends StatelessWidget {
  const _NativeExperienceCard();

  @override
  Widget build(BuildContext context) => const _InfoCard(
        icon: Icons.devices_rounded,
        title: 'Standalone native interface',
        body: 'Navigation, cards, menus and actions are rendered by Flutter. The app does not embed the EOT website inside a WebView.',
      );
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title, body;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: EotTheme.panel,
          border: Border.all(color: EotTheme.border),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 21, color: EotTheme.purple),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 5),
                  Text(body, style: const TextStyle(color: EotTheme.muted, fontSize: 10, height: 1.5)),
                ],
              ),
            ),
          ],
        ),
      );
}

