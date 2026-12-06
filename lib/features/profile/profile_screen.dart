import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme.dart';
import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../../widgets/vp_panel.dart';
import '../kyc/sumsub_launcher.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _pending = false;
  bool _avatarPending = false;

  String _kycLabel(String status) {
    switch (status) {
      case 'verified':
        return 'Verified';
      case 'pending':
        return 'Pending review';
      case 'rejected':
        return 'Rejected';
      default:
        return 'Not verified';
    }
  }

  Color _kycColor(String status) {
    switch (status) {
      case 'verified':
        return VpColors.forest;
      case 'pending':
        return const Color(0xFFB45309);
      case 'rejected':
        return const Color(0xFFB42318);
      default:
        return VpColors.ink.withValues(alpha: 0.55);
    }
  }

  Color _kycFill(String status) {
    switch (status) {
      case 'verified':
        return const Color(0xFFE7F0EB);
      case 'pending':
        return const Color(0xFFFFF4E5);
      case 'rejected':
        return const Color(0xFFFEECEC);
      default:
        return const Color(0xFFF0EDE6);
    }
  }

  Future<void> _refreshUser() async {
    final session = ref.read(sessionProvider).value;
    if (session == null) return;
    final user = await ref.read(apiClientProvider).me();
    await ref.read(sessionProvider.notifier).save(Session(token: session.token, user: user));
  }

  Future<void> _pickAvatar() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 85,
    );
    if (picked == null) return;
    setState(() => _avatarPending = true);
    try {
      final api = ref.read(apiClientProvider);
      final url = await api.uploadImage(File(picked.path), purpose: 'profile');
      if (url.isEmpty) throw ApiError('Upload did not return a URL.', 'upload_failed');
      final user = await api.updateAvatar(url);
      final session = ref.read(sessionProvider).value;
      if (session != null) {
        await ref.read(sessionProvider.notifier).save(Session(token: session.token, user: user));
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(actionNotice(error)),
          backgroundColor: VpColors.ink,
        ),
      );
    } finally {
      if (mounted) setState(() => _avatarPending = false);
    }
  }

  Future<void> _verify() async {
    setState(() => _pending = true);
    try {
      await launchSumsubKyc(ref);
      final status = await ref.read(apiClientProvider).syncKyc();
      final session = ref.read(sessionProvider).value;
      if (session != null) {
        await ref.read(sessionProvider.notifier).save(
              Session(token: session.token, user: session.user.copyWith(kycStatus: status)),
            );
      }
      await _refreshUser();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(actionNotice(error)),
          backgroundColor: VpColors.ink,
        ),
      );
    } finally {
      if (mounted) setState(() => _pending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider).value;
    final user = session?.user;
    final verified = user?.isKycVerified == true;
    final kycStatus = user?.kycStatus ?? 'none';
    final avatarUrl = (user?.avatarUrl ?? '').trim();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text('Profile', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        VpPanel(
          shadowColor: VpColors.gold,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: _avatarPending ? null : _pickAvatar,
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          CircleAvatar(
                            radius: 44,
                            backgroundColor: const Color(0xFFE7F0EB),
                            backgroundImage: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
                            child: avatarUrl.isEmpty
                                ? Text(
                                    (user?.name.isNotEmpty == true ? user!.name[0] : '?').toUpperCase(),
                                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                          color: VpColors.forest,
                                        ),
                                  )
                                : null,
                          ),
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: VpColors.forest,
                              shape: BoxShape.circle,
                            ),
                            child: _avatarPending
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Icon(Icons.camera_alt, size: 14, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tap to change photo',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text('Name', style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: 4),
              Text(user?.name ?? ''),
              const SizedBox(height: 12),
              Text('Email', style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: 4),
              Text(user?.email ?? ''),
              const SizedBox(height: 12),
              Text('Role', style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: 4),
              Text(roleLabel(user?.role ?? '')),
              const SizedBox(height: 12),
              Text('Identity', style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: _kycFill(kycStatus),
                  border: Border.all(color: _kycColor(kycStatus), width: 2),
                ),
                child: Text(
                  _kycLabel(kycStatus).toUpperCase(),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: _kycColor(kycStatus),
                        fontSize: 11,
                      ),
                ),
              ),
            ],
          ),
        ),
        if (verified) ...[
          const SizedBox(height: 16),
          VpPanel(
            shadowColor: VpColors.forest,
            child: Text(
              user?.isGuide == true
                  ? 'Your identity is verified.'
                  : 'Your identity is verified. Wallet features are unlocked.',
            ),
          ),
        ] else ...[
          const SizedBox(height: 16),
          VpButton(
            label: kycStatus == 'rejected' ? 'Try verification again' : 'Verify identity',
            pending: _pending,
            onPressed: _verify,
          ),
        ],
        const SizedBox(height: 16),
        VpButton(
          label: 'Log out',
          filled: false,
          gold: false,
          onPressed: () async {
            await ref.read(sessionProvider.notifier).clear();
            if (context.mounted) context.go('/');
          },
        ),
      ],
    );
  }
}
