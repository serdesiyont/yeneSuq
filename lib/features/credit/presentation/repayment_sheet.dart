import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../data/credit.dart';

class RepaymentSheet extends StatefulWidget {
  final Credit credit;
  final Future<void> Function(double amount) onSubmit;

  const RepaymentSheet({
    super.key,
    required this.credit,
    required this.onSubmit,
  });

  @override
  State<RepaymentSheet> createState() => _RepaymentSheetState();
}

class _RepaymentSheetState extends State<RepaymentSheet> {
  final _amountController = TextEditingController();
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _amountController.text = widget.credit.balance.toStringAsFixed(2);
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 32,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text('Record Payment', style: AppType.h1),
          const SizedBox(height: 8),
          Text(
            widget.credit.isGiven
                ? '${widget.credit.customerName} owes ${Money.format(widget.credit.balance)}'
                : 'You owe ${widget.credit.customerName} ${Money.format(widget.credit.balance)}',
            style: AppType.body,
          ),
          const SizedBox(height: 20),
          Text('Amount', style: AppType.caption),
          const SizedBox(height: 8),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: AppType.balance.copyWith(
              fontFeatures: AppType.tabular,
            ),
            textAlign: TextAlign.right,
            decoration: InputDecoration(
              prefixText: '\$ ',
              prefixStyle: AppType.balance.copyWith(
                color: AppColors.textMuted,
                fontFeatures: AppType.tabular,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: [
              ActionChip(
                label: Text('Full: ${Money.format(widget.credit.balance)}'),
                onPressed: () {
                  _amountController.text =
                      widget.credit.balance.toStringAsFixed(2);
                },
              ),
              ActionChip(
                label: Text('Half: ${Money.format(widget.credit.balance / 2)}'),
                onPressed: () {
                  _amountController.text =
                      (widget.credit.balance / 2).toStringAsFixed(2);
                },
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _submitting
                  ? null
                  : () async {
                      final amount = double.tryParse(_amountController.text);
                      if (amount == null || amount <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Enter a valid amount'),
                            backgroundColor: AppColors.danger,
                          ),
                        );
                        return;
                      }

                      setState(() => _submitting = true);
                      try {
                        await widget.onSubmit(amount);
                      } finally {
                        if (mounted) setState(() => _submitting = false);
                      }
                    },
              child: _submitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      'Record Payment',
                      style: AppType.label.copyWith(color: Colors.white),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
