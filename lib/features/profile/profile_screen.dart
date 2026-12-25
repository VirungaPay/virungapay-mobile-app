import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme.dart';
import '../../data/country_codes.dart';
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
  final _phone = TextEditingController();
  String _countryIso = 'UG';
  bool _pending = false;
  bool _avatarPending = false;
  bool _phonePending = false;
  bool _phoneLoaded = false;
  bool _editingPhone = false;

  String get _dialCode => countryDialCodes
      .firstWhere((country) => country.iso == _countryIso, orElse: () => countryDialCodes.first)
      .dialCode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || _phoneLoaded) return;
      try {
        await _refreshUser();
      } catch (_) {
        if (!mounted) return;
        final phone = ref.read(sessionProvider).value?.user.phone ?? '';
        setState(() {
          _applyPhone(phone);
          _editingPhone = phone.trim().isEmpty;
          _phoneLoaded = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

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
    if (mounted) {
      setState(() {
        _applyPhone(user.phone);
        _editingPhone = user.phone.trim().isEmpty;
        _phoneLoaded = true;
      });
    }
  }

  void _applyPhone(String phone) {
    final split = splitInternationalPhone(phone, fallbackDialCode: _dialCode);
    _countryIso = countryDialCodes
        .firstWhere((country) => country.dialCode == split.dialCode, orElse: () => countryDialCodes.first)
        .iso;
    _phone.text = split.local;
  }

  Future<void> _savePhone() async {
    final pasted = _phone.text.trim();
    if (pasted.startsWith('+') || pasted.startsWith('00')) {
      _applyPhone(pasted);
    }
    final phone = composeInternationalPhone(_dialCode, _phone.text);
    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter the phone number without the country code.')),
      );
      return;
    }
    setState(() => _phonePending = true);
    try {
      final user = await ref.read(apiClientProvider).updatePhone(phone);
      final session = ref.read(sessionProvider).value;
      if (session != null) {
        await ref.read(sessionProvider.notifier).save(Session(token: session.token, user: user));
      }
      if (!mounted) return;
      setState(() {
        _applyPhone(user.phone);
        _editingPhone = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Phone number saved.'), backgroundColor: VpColors.ink),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(actionNotice(error)), backgroundColor: VpColors.ink),
      );
    } finally {
      if (mounted) setState(() => _phonePending = false);
    }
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
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: VpColors.gold,
                        border: Border.all(color: VpColors.ink, width: 2),
                      ),
                      child: Text(
                        roleLabel(user?.role ?? '').toUpperCase(),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              fontSize: 11,
                              letterSpacing: 1.1,
                            ),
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
              if (user?.isTourist == true) ...[
                const SizedBox(height: 12),
                Text('Phone', style: Theme.of(context).textTheme.labelSmall),
                const SizedBox(height: 4),
                if (!_editingPhone && (user?.phone ?? '').isNotEmpty)
                  Row(
                    children: [
                      Expanded(child: Text(user!.phone)),
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 36,
                        child: Material(
                          color: Colors.white,
                          child: InkWell(
                            onTap: () => setState(() => _editingPhone = true),
                            child: Container(
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                border: Border.all(color: VpColors.ink, width: 2),
                              ),
                              child: Text(
                                'Edit',
                                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.8,
                                      fontSize: 13,
                                    ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                else ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 118,
                        child: DropdownButtonFormField<String>(
                          key: ValueKey(_countryIso),
                          initialValue: _countryIso,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                          ),
                          items: [
                            for (final country in countryDialCodes)
                              DropdownMenuItem(
                                value: country.iso,
                                child: Text(country.label, style: monoStyle(fontSize: 13)),
                              ),
                          ],
                          onChanged: _phonePending
                              ? null
                              : (iso) {
                                  if (iso == null) return;
                                  setState(() => _countryIso = iso);
                                },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _phone,
                          keyboardType: TextInputType.phone,
                          style: monoStyle(fontSize: 16),
                          decoration: const InputDecoration(hintText: '700000000'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Card top-up needs a phone number with a country code.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  VpButton(label: 'Save phone', pending: _phonePending, onPressed: _savePhone),
                ],
              ],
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
