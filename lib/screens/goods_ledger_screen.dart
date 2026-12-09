import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class GoodsLedgerScreen extends ConsumerStatefulWidget {
  const GoodsLedgerScreen({super.key});

  @override
  ConsumerState<GoodsLedgerScreen> createState() => _GoodsLedgerScreenState();
}

class _GoodsLedgerScreenState extends ConsumerState<GoodsLedgerScreen> {
  final _searchController = TextEditingController();
  String _filterBy = '전체';
  String? _selectedId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final goods = ref.watch(goodsProvider);
    final query = _searchController.text.trim().toLowerCase();
    final filtered = goods.where((g) {
      if (query.isEmpty) return true;
      return switch (_filterBy) {
        '굿즈명' => g.name.toLowerCase().contains(query),
        '전달자' => g.giver.toLowerCase().contains(query),
        '수령자' => g.receiver.toLowerCase().contains(query),
        _ => g.name.toLowerCase().contains(query) ||
            g.giver.toLowerCase().contains(query) ||
            g.receiver.toLowerCase().contains(query),
      };
    }).toList();

    final waitingCount = filtered.where((g) => !g.isReceived).length;
    final selected = filtered.isEmpty
        ? null
        : filtered.firstWhere(
            (g) => g.id == _selectedId,
            orElse: () => filtered.first,
          );
    final width = MediaQuery.sizeOf(context).width;
    final isSplit = width >= 1024;
    final isCompact = width < 768;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 16 : 52,
        vertical: isCompact ? 18 : 32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '뉴치산 · 나눔 기록',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '굿즈대장',
                      style: TextStyle(
                        fontSize: isCompact ? 24 : 29,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '전달부터 수령 인증까지 한곳에 기록해요.',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => _showAddGoodsDialog(context),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('굿즈 등록'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 5,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceCard,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.border),
                    ),
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _searchController,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: '굿즈명, 전달자, 수령자로 검색',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.close),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {});
                                    },
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          children: ['전체', '굿즈명', '전달자', '수령자'].map((label) {
                            final active = _filterBy == label;
                            return ChoiceChip(
                              label: Text(label),
                              selected: active,
                              selectedColor: AppColors.softIndigo,
                              onSelected: (_) =>
                                  setState(() => _filterBy = label),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Text(
                              '굿즈 기록 ${filtered.length}건',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.softIndigo,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '수령 대기 $waitingCount건',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Divider(height: 1),
                        Expanded(
                          child: ListView.separated(
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final item = filtered[index];
                              return ListTile(
                                selected: selected?.id == item.id,
                                selectedTileColor:
                                    AppColors.softIndigo.withValues(alpha: 0.45),
                                onTap: () =>
                                    setState(() => _selectedId = item.id),
                                title: Text(
                                  item.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  '${item.giver} → ${item.receiver} · ${item.dateLabel}',
                                ),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: item.isReceived
                                        ? AppColors.statusMintBg
                                        : AppColors.softIndigo,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    item.isReceived ? '수령 완료' : '수령 대기',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: item.isReceived
                                          ? AppColors.statusMintText
                                          : AppColors.onSecondaryContainer,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (isSplit && selected != null) ...[
                  const SizedBox(width: 24),
                  Expanded(
                    flex: 5,
                    child: _GoodsDetailCard(item: selected),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddGoodsDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final giverCtrl = TextEditingController(text: '김민수');
    final receiverCtrl = TextEditingController();
    final memoCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('굿즈 등록'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: '굿즈명'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: giverCtrl,
                decoration: const InputDecoration(labelText: '전달자'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: receiverCtrl,
                decoration: const InputDecoration(labelText: '수령자'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: memoCtrl,
                decoration: const InputDecoration(labelText: '보관 위치 / 메모'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty ||
                  receiverCtrl.text.trim().isEmpty) {
                return;
              }
              ref.read(goodsProvider.notifier).addGoods(
                    name: nameCtrl.text.trim(),
                    giver: giverCtrl.text.trim(),
                    receiver: receiverCtrl.text.trim(),
                    memo: memoCtrl.text.trim(),
                  );
              Navigator.pop(ctx);
            },
            child: const Text('등록'),
          ),
        ],
      ),
    );
  }
}

class _GoodsDetailCard extends ConsumerWidget {
  const _GoodsDetailCard({required this.item});

  final GoodsItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                '굿즈 상세',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: item.isReceived
                      ? AppColors.statusMintBg
                      : AppColors.softIndigo,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  item.isReceived ? '수령 완료' : '수령 대기',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: item.isReceived
                        ? AppColors.statusMintText
                        : AppColors.onSecondaryContainer,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            item.name,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Text('전달자: ${item.giver}'),
          const SizedBox(height: 4),
          Text('수령자: ${item.receiver}'),
          const SizedBox(height: 4),
          Text('등록일: ${item.dateLabel}'),
          if (item.memo.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              item.memo,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ],
          if (item.verifiedAt != null) ...[
            const SizedBox(height: 12),
            Text(
              '수령 인증 시각: ${item.verifiedAt}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.statusMintText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const Spacer(),
          if (!item.isReceived)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  ref.read(goodsProvider.notifier).verifyReceipt(item.id);
                },
                icon: const Icon(Icons.camera_alt_outlined, size: 18),
                label: const Text('수령 인증 완료 처리'),
              ),
            ),
        ],
      ),
    );
  }
}
