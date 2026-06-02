import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/game_models.dart';

class HorseBetCard extends StatefulWidget {
  final Horse horse;
  final int? existingStake;
  final int balance;
  final Function(int) onBet;

  const HorseBetCard({
    super.key,
    required this.horse,
    this.existingStake,
    required this.balance,
    required this.onBet,
  });

  @override
  State<HorseBetCard> createState() => _HorseBetCardState();
}

class _HorseBetCardState extends State<HorseBetCard> {
  late TextEditingController _stakeController;
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _stakeController = TextEditingController(
      text: widget.existingStake?.toString() ?? '',
    );
    _isExpanded = widget.existingStake != null;
  }

  @override
  void dispose() {
    _stakeController.dispose();
    super.dispose();
  }

  void _placeQuickBet(int amount) {
    if (amount > widget.balance) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Số dư không đủ!'),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }
    HapticFeedback.mediumImpact();
    widget.onBet(amount);
    _stakeController.text = amount.toString();
  }

  void _placeCustomBet() {
    final amount = int.tryParse(_stakeController.text);
    if (amount == null || amount <= 0) {
      HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Nhập số tiền hợp lệ!'),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }
    if (amount > widget.balance) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Số dư không đủ!'),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }
    HapticFeedback.mediumImpact();
    widget.onBet(amount);
  }

  @override
  Widget build(BuildContext context) {
    final hasBet = widget.existingStake != null;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasBet
              ? Colors.amber.withValues(alpha: 0.5)
              : Colors.white.withValues(alpha: 0.08),
          width: hasBet ? 2 : 1,
        ),
        color: hasBet
            ? Colors.amber.withValues(alpha: 0.08)
            : Colors.white.withValues(alpha: 0.04),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => setState(() => _isExpanded = !_isExpanded),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    _buildHorseIcon(),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.amber.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '#${widget.horse.number}',
                                  style: const TextStyle(
                                    color: Color(0xFFFFD700),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  widget.horse.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tỷ lệ ăn: ${widget.horse.odds}x',
                            style: TextStyle(
                              color: _getOddsColor(widget.horse.odds),
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (hasBet) ...[
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${widget.existingStake}',
                            style: const TextStyle(
                              color: Color(0xFFFFD700),
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          ),
                          Text(
                            '= ${(widget.existingStake! * widget.horse.odds).toInt()}',
                            style: const TextStyle(
                              color: Colors.greenAccent,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: () {
                          _stakeController.clear();
                          widget.onBet(0);
                        },
                        icon: const Icon(Icons.close, color: Colors.red, size: 20),
                        constraints: const BoxConstraints(),
                        padding: EdgeInsets.zero,
                      ),
                    ] else
                      Icon(
                        _isExpanded ? Icons.expand_less : Icons.expand_more,
                        color: Colors.white30,
                      ),
                  ],
                ),
                if (_isExpanded) ...[
                  const SizedBox(height: 16),
                  const Divider(color: Colors.white12),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      for (final amount in [10, 50, 100, 200])
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: _buildQuickBetButton(amount),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _stakeController,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Tùy chỉnh...',
                            hintStyle: const TextStyle(color: Colors.white30),
                            filled: true,
                            fillColor: Colors.white.withValues(alpha: 0.08),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                color: Color(0xFFFFD700),
                                width: 1.5,
                              ),
                            ),
                          ),
                          onSubmitted: (_) => _placeCustomBet(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton(
                        onPressed: _placeCustomBet,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFD700),
                          foregroundColor: const Color(0xFF1a1a2e),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'ĐẶT',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHorseIcon() {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: widget.horse.color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: widget.horse.saddleColor,
          width: 3,
        ),
        boxShadow: [
          BoxShadow(
            color: widget.horse.color.withValues(alpha: 0.4),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: Text(
          '${widget.horse.number}',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
      ),
    );
  }

  Widget _buildQuickBetButton(int amount) {
    final canAfford = amount <= widget.balance;
    return GestureDetector(
      onTap: canAfford ? () => _placeQuickBet(amount) : null,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: canAfford
              ? Colors.white.withValues(alpha: 0.1)
              : Colors.white.withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: canAfford
                ? Colors.white.withValues(alpha: 0.15)
                : Colors.white.withValues(alpha: 0.05),
          ),
        ),
        child: Text(
          '$amount',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: canAfford ? Colors.white : Colors.white30,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Color _getOddsColor(double odds) {
    if (odds <= 2.0) return Colors.greenAccent;
    if (odds <= 3.5) return Colors.lightGreenAccent;
    if (odds <= 5.0) return Colors.yellow;
    return Colors.orange;
  }
}
