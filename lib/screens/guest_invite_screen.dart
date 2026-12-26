import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api_client.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_image.dart';
import '../widgets/image_lightbox.dart';
import '../widgets/responsive_dialog.dart';
import '../widgets/web_dialog_helper.dart';

const _guestNicknamePrefKey = 'guest_invite_nickname';

/// Formats the remaining time until [expiresAt] (e.g. `남은 시간 00:04:59`).
String formatInviteRemaining(DateTime expiresAt, DateTime now) {
  final diff = expiresAt.difference(now);
  if (diff.isNegative || diff == Duration.zero) return '만료됨';
  if (diff.inHours >= 24) {
    final days = (diff.inHours / 24).ceil();
    return '$days일 남음';
  }
  String two(int n) => n.toString().padLeft(2, '0');
  return '남은 시간 ${two(diff.inHours)}:${two(diff.inMinutes % 60)}:${two(diff.inSeconds % 60)}';
}

String formatInviteExpiry(DateTime expiresAt) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${expiresAt.year}.${two(expiresAt.month)}.${two(expiresAt.day)} '
      '${two(expiresAt.hour)}:${two(expiresAt.minute)}까지';
}

class GuestInviteScreen extends ConsumerStatefulWidget {
  const GuestInviteScreen({super.key, required this.token});

  final String token;

  @override
  ConsumerState<GuestInviteScreen> createState() => _GuestInviteScreenState();
}

class _GuestInviteScreenState extends ConsumerState<GuestInviteScreen> {
  final _nicknameController = TextEditingController();
  final _pinController = TextEditingController();
  bool _submitted = false;
  bool _submitting = false;
  String _submittedName = '';
  String? _formError;
  Reservation? _fetchedReservation;
  List<Participant>? _participants;
  DateTime? _expiresAt;
  bool _expired = false;
  bool _canRegister = true;
  bool _invalid = false;
  Timer? _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadSavedNickname();
    Future.microtask(_loadInvite);
  }

  Future<void> _loadSavedNickname() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_guestNicknamePrefKey);
      if (saved != null && saved.isNotEmpty && mounted) {
        if (_nicknameController.text.isEmpty) {
          _nicknameController.text = saved;
        }
      }
    } catch (_) {}
  }

  Future<void> _saveNickname(String nickname) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_guestNicknamePrefKey, nickname);
    } catch (_) {}
  }

  Future<void> _loadInvite() async {
    try {
      final details = await ref
          .read(reservationRepositoryProvider)
          .fetchInviteByToken(widget.token);
      if (details != null && mounted) {
        setState(() {
          _fetchedReservation = details.reservation;
          _participants = details.participants;
          _expiresAt = details.expiresAt;
          _expired = details.isExpired;
          _canRegister = details.canRegister;
        });
        _startTicker();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 410) {
        setState(() => _expired = true);
      } else if (e.statusCode == 404) {
        setState(() => _invalid = true);
      }
    } catch (_) {}
  }

  void _startTicker() {
    _ticker?.cancel();
    if (_expiresAt == null || _expired) return;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final now = DateTime.now();
      setState(() {
        _now = now;
        if (!now.isBefore(_expiresAt!)) {
          _expired = true;
          _ticker?.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _nicknameController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final nick = _nicknameController.text.trim();
    final pin = _pinController.text.trim();
    if (nick.isEmpty) {
      setState(() => _formError = '닉네임을 입력해 주세요.');
      return;
    }
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      setState(() => _formError = 'PIN은 숫자 4자리여야 해요.');
      return;
    }
    setState(() {
      _formError = null;
      _submitting = true;
    });
    try {
      final participants =
          await ref.read(reservationsProvider.notifier).joinAsGuestAsync(
                token: widget.token,
                nickname: nick,
                pin: pin,
              );
      unawaited(_saveNickname(nick));
      if (!mounted) return;
      setState(() {
        _submitted = true;
        _submittedName = nick;
        _submitting = false;
        if (participants.isNotEmpty) _participants = participants;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        if (e.statusCode == 410) {
          _expired = true;
        } else {
          _formError = e.message;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _formError = '참가 등록에 실패했어요. 잠시 후 다시 시도해 주세요.';
      });
    }
  }

  Future<void> _showCancelDialog() async {
    final nickCtrl = TextEditingController(text: _nicknameController.text);
    final pinCtrl = TextEditingController();
    String? error;
    final done = await showWebDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => ResponsiveAlertDialog(
          maxContentWidth: 440,
          title: const Text('등록 취소'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nickCtrl,
                decoration: const InputDecoration(labelText: '닉네임'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: pinCtrl,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'PIN (숫자 4자리)',
                  counterText: '',
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(error!, style: TextStyle(color: Colors.red.shade700)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('닫기'),
            ),
            FilledButton(
              onPressed: () async {
                final nick = nickCtrl.text.trim();
                final pin = pinCtrl.text.trim();
                if (nick.isEmpty || !RegExp(r'^\d{4}$').hasMatch(pin)) {
                  setDialogState(() => error = '닉네임과 4자리 PIN을 입력해 주세요.');
                  return;
                }
                try {
                  final list = await ref
                      .read(reservationsProvider.notifier)
                      .cancelGuestAsync(
                        token: widget.token,
                        nickname: nick,
                        pin: pin,
                      );
                  if (mounted) {
                    setState(() {
                      if (list.isNotEmpty || _participants != null) {
                        _participants = list;
                      }
                      _submitted = false;
                    });
                  }
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } on ApiException catch (e) {
                  if (e.statusCode == 410 && mounted) {
                    setState(() => _expired = true);
                    if (ctx.mounted) Navigator.of(ctx).pop(false);
                    return;
                  }
                  setDialogState(() => error = e.message);
                } catch (_) {
                  setDialogState(() => error = '등록 취소에 실패했어요.');
                }
              },
              child: const Text('등록 취소하기'),
            ),
          ],
        ),
      ),
    );
    // Controllers are intentionally not disposed here: the dialog is still
    // animating out and would otherwise rebuild with disposed controllers.
    if (done == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('참가 등록을 취소했어요.'),
          duration: Duration(seconds: 5),
        ),
      );
    }
  }

  Widget _participantList(List<Participant> participants, {bool isCompact = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '참가자 ${participants.length}명',
          style: TextStyle(
            fontSize: isCompact ? 13 : 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in participants)
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isCompact ? 10 : 12,
                  vertical: isCompact ? 5 : 6,
                ),
                decoration: BoxDecoration(
                  color: p.isGuest
                      ? AppColors.tertiaryContainer
                      : AppColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  p.isGuest
                      ? '${p.name} · 게스트'
                      : (p.isHost ? '${p.name} · 주최자' : p.name),
                  style: TextStyle(
                    fontSize: isCompact ? 12.5 : 14,
                    fontWeight: FontWeight.w700,
                    color: p.isGuest
                        ? AppColors.onTertiaryContainer
                        : AppColors.onSecondaryContainer,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _expiryBanner({required bool isCompact}) {
    final expiresAt = _expiresAt;
    if (_expired) {
      return Container(
        key: const Key('invite-expired-banner'),
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: isCompact ? 16 : 22,
          vertical: isCompact ? 14 : 18,
        ),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.red.shade200),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: isCompact ? 44 : 52,
              height: isCompact ? 44 : 52,
              decoration: BoxDecoration(
                color: Colors.red.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.timer_off_outlined,
                size: isCompact ? 24 : 28,
                color: Colors.red.shade800,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '신규 등록 마감',
                    style: TextStyle(
                      fontSize: isCompact ? 12 : 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.red.shade800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '링크 유효 기간이 만료되어 신규 참가 등록이 마감되었어요. 모임 종료 전까지 참가자 명단 확인 및 기존 등록 취소는 가능합니다.',
                    style: TextStyle(
                      fontSize: isCompact ? 13 : 14,
                      color: Colors.red.shade800,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    if (expiresAt == null) return const SizedBox.shrink();
    return Container(
      key: const Key('invite-expiry-banner'),
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 16 : 22,
        vertical: isCompact ? 14 : 18,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Row(
        children: [
          Container(
            width: isCompact ? 44 : 52,
            height: isCompact ? 44 : 52,
            decoration: const BoxDecoration(
              color: AppColors.secondaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.timer_outlined,
              size: isCompact ? 24 : 28,
              color: AppColors.primaryStrong,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '초대 링크 유효 시간',
                  style: TextStyle(
                    fontSize: isCompact ? 12 : 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  formatInviteRemaining(expiresAt, _now),
                  style: TextStyle(
                    fontSize: isCompact ? 20 : 26,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryStrong,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  formatInviteExpiry(expiresAt),
                  style: TextStyle(
                    fontSize: isCompact ? 13 : 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reservations = ref.watch(reservationsProvider);
    final matched = reservations.where((r) => r.inviteToken == widget.token);
    final reservation = _fetchedReservation ??
        (matched.isNotEmpty
            ? matched.first
            : (reservations.isNotEmpty && !_invalid
                ? reservations.first
                : null));
    final participants = _participants ?? reservation?.participants ?? const [];
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 920;
    final isCompact = width < 600;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          Container(
            height: 71,
            color: AppColors.surface,
            padding: EdgeInsets.symmetric(horizontal: isWide ? 52 : (isCompact ? 12 : 16)),
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                      onTap: () => context.go('/'),
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '뉴치산 통합 관리 사이트',
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                              fontSize: isWide ? 21 : (isCompact ? 15 : 16),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: isCompact ? 6 : 12),
                TextButton.icon(
                  onPressed: () => context.go('/'),
                  icon: const Icon(Icons.calendar_month_outlined, size: 16),
                  label: const Text('캘린더'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primaryStrong,
                    padding: isCompact
                        ? const EdgeInsets.symmetric(horizontal: 6, vertical: 4)
                        : null,
                    minimumSize: isCompact ? Size.zero : null,
                    tapTargetSize:
                        isCompact ? MaterialTapTargetSize.shrinkWrap : null,
                  ),
                ),
                SizedBox(width: isCompact ? 4 : 8),
                OutlinedButton(
                  onPressed: () => context.go('/login'),
                  child: const Text('로그인'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: _invalid
                    ? ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: const Card(
                          child: Padding(
                            padding: EdgeInsets.all(28),
                            child: Text(
                              '종료된 모임이거나 유효하지 않은 초대 링크입니다.',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      )
                    : _submitted
                        ? _buildDone(reservation, participants, isCompact)
                        : _buildLanding(
                            reservation,
                            participants,
                            isWide,
                            isCompact,
                          ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDone(
    Reservation? reservation,
    List<Participant> participants,
    bool isCompact,
  ) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 500),
      child: Card(
        child: Padding(
          padding: EdgeInsets.all(isCompact ? 20 : 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: AppColors.tertiaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: AppColors.onTertiaryContainer,
                    size: 28,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                '참가가 완료됐어요!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                '$_submittedName 님, 모임에서 만나요.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              if (reservation != null)
                _reservationSummary(reservation, isCompact),
              const SizedBox(height: 14),
              _participantList(participants, isCompact: isCompact),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: _showCancelDialog,
                icon: const Icon(Icons.cancel_outlined, size: 16),
                label: const Text('등록 취소'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => context.go('/'),
                icon: const Icon(Icons.arrow_back, size: 16),
                label: const Text('캘린더로 돌아가기'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _reservationSummary(Reservation reservation, bool isCompact) {
    final thumb = isCompact ? 76.0 : 88.0;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.guestHeroTint,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: reservation.imageAsset.trim().isEmpty
                ? null
                : () => ImageLightbox.show(
                      context,
                      images: [reservation.imageAsset],
                    ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AppImage(
                source: reservation.imageAsset,
                width: thumb,
                height: thumb,
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  reservation.title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: isCompact ? 16 : 18,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  reservation.fullScheduleDateTimeLabel,
                  style: TextStyle(
                    fontSize: isCompact ? 12.5 : 14,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _recruitmentClosedBanner({required bool isCompact}) {
    return Container(
      key: const Key('invite-recruitment-closed-banner'),
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 16 : 22,
        vertical: isCompact ? 14 : 18,
      ),
      decoration: BoxDecoration(
        color: AppColors.recruitmentClosedSoftBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.recruitmentClosedBorder,
          width: 1.5,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: isCompact ? 44 : 52,
            height: isCompact ? 44 : 52,
            decoration: const BoxDecoration(
              color: AppColors.recruitmentClosedFill,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.lock,
              size: isCompact ? 24 : 28,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '모집 마감',
                  style: TextStyle(
                    fontSize: isCompact ? 12 : 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.recruitmentClosedText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '모집이 마감된 일정입니다. 신규 게스트 참가 신청은 마감되었으며, 참가자 명단 확인 및 기존 등록 취소는 가능합니다.',
                  style: TextStyle(
                    fontSize: isCompact ? 13 : 14,
                    color: AppColors.onSurface,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLanding(
    Reservation? reservation,
    List<Participant> participants,
    bool isWide,
    bool isCompact,
  ) {
    final thumb = isCompact ? 82.0 : 104.0;
    final isRecruitmentClosed =
        (reservation != null && reservation.isClosed) ||
            (!_expired && !_canRegister);
    final registrationClosed = _expired || isRecruitmentClosed;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1080),
      child: Flex(
        direction: isWide ? Axis.horizontal : Axis.vertical,
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            flex: isWide ? 6 : 0,
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.all(isCompact ? 20 : 30),
              decoration: BoxDecoration(
                color: AppColors.guestHeroTint,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.secondaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'GUEST INVITATION',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSecondaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '모임에 초대받았어요',
                    style: TextStyle(
                      fontSize: isCompact ? 26 : 34,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '로그인 없이 닉네임과 PIN만으로 모임에 참가할 수 있어요.',
                    style: TextStyle(
                      fontSize: isCompact ? 14 : 16,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _expiryBanner(isCompact: isCompact),
                  if (!_expired && isRecruitmentClosed) ...[
                    const SizedBox(height: 12),
                    _recruitmentClosedBanner(isCompact: isCompact),
                  ],
                  const SizedBox(height: 16),
                  if (reservation != null)
                    Container(
                      padding: EdgeInsets.all(isCompact ? 14 : 18),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLowest,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.outlineVariant),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              GestureDetector(
                                onTap: reservation.imageAsset.trim().isEmpty
                                    ? null
                                    : () => ImageLightbox.show(
                                          context,
                                          images: [reservation.imageAsset],
                                        ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: AppImage(
                                    source: reservation.imageAsset,
                                    width: thumb,
                                    height: thumb,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      reservation.title,
                                      style: TextStyle(
                                        fontSize: isCompact ? 18 : 22,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      reservation.scheduleDateLabel,
                                      style: TextStyle(
                                        fontSize: isCompact ? 13.5 : 15.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primaryStrong,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '주최자 ${reservation.hostName} · 참가인원 ${participants.length}명',
                                      style: TextStyle(
                                        fontSize: isCompact ? 12.5 : 14,
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _participantList(participants, isCompact: isCompact),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: isWide ? 24 : 0,
            height: isWide ? 0 : 20,
          ),
          Flexible(
            flex: isWide ? 4 : 0,
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(isCompact ? 20 : 26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '게스트로 참가하기',
                      style: TextStyle(
                        fontSize: isCompact ? 20 : 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '참가자 목록에 표시될 닉네임과, 등록 취소에 사용할 PIN을 입력해 주세요.',
                      style: TextStyle(
                        fontSize: isCompact ? 13 : 14,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      '닉네임',
                      style:
                          TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      key: const Key('guest-nickname-field'),
                      controller: _nicknameController,
                      enabled: !registrationClosed,
                      decoration: const InputDecoration(
                        hintText: '예: 달빛책방',
                        helperText: '다른 참가자에게도 닉네임이 보여요.',
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'PIN (숫자 4자리)',
                      style:
                          TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      key: const Key('guest-pin-field'),
                      controller: _pinController,
                      enabled: !registrationClosed,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        hintText: '0000',
                        counterText: '',
                        helperText: '등록을 취소할 때 필요해요. 잊지 마세요!',
                      ),
                    ),
                    if (_formError != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _formError!,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.red.shade700,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        backgroundColor: AppColors.primaryStrong,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: registrationClosed
                            ? AppColors.recruitmentClosedFill
                            : null,
                        disabledForegroundColor:
                            registrationClosed ? Colors.white : null,
                      ),
                      onPressed:
                          (registrationClosed || _submitting) ? null : _submit,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            registrationClosed
                                ? Icons.lock
                                : Icons.person_add_alt_1_outlined,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _expired
                                ? '신규 등록 마감'
                                : (isRecruitmentClosed
                                    ? '모집 마감됨'
                                    : '게스트로 참가하기'),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _showCancelDialog,
                      child: const Text('등록 취소'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
