import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../data/sale.dart';

class PaymentSheet extends StatefulWidget {
  final double total;
  final Future<void> Function(
    double amountPaid,
    PaymentStatus status,
    String? customerName,
    String? customerPhone,
    String? note,
  ) onSubmit;

  const PaymentSheet({
    super.key,
    required this.total,
    required this.onSubmit,
  });

  @override
  State<PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<PaymentSheet> {
  bool _isCredit = false;
  final _customerNameController = TextEditingController();
  final _customerPhoneController = TextEditingController();
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _customerNameController.dispose();
    _customerPhoneController.dispose();
    _noteController.dispose();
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
          Text('Payment', style: AppType.h1),
          const SizedBox(height: 4),
          Text(
            'Total ${Money.format(widget.total)}',
            style: AppType.body.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 16),

          // Cash / Credit selector
          Row(
            children: [
              _MethodCard(
                label: 'Cash',
                icon: Icons.payments_outlined,
                selected: !_isCredit,
                onTap: () => setState(() => _isCredit = false),
              ),
              const SizedBox(width: 12),
              _MethodCard(
                label: 'Credit',
                icon: Icons.account_balance_wallet_outlined,
                selected: _isCredit,
                onTap: () => setState(() => _isCredit = true),
              ),
            ],
          ),

          if (_isCredit) ...[
            const SizedBox(height: 20),
            Text(
              'Credit registered as owed by the customer',
              style: AppType.caption.copyWith(color: AppColors.danger),
            ),
            const SizedBox(height: 12),
            Text('Customer Name', style: AppType.caption),
            const SizedBox(height: 8),
            TextField(
              controller: _customerNameController,
              decoration: const InputDecoration(
                hintText: 'Enter customer name',
              ),
            ),
            const SizedBox(height: 12),
            Text('Customer Phone (optional)', style: AppType.caption),
            const SizedBox(height: 8),
            TextField(
              controller: _customerPhoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                hintText: 'Enter phone number',
              ),
            ),
          ],

          const SizedBox(height: 16),
          Text('Notes (optional)', style: AppType.caption),
          const SizedBox(height: 8),
          TextField(
            controller: _noteController,
            maxLines: 2,
            decoration: const InputDecoration(
              hintText: 'Add a note',
            ),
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
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                final status =
                    _isCredit ? PaymentStatus.credit : PaymentStatus.paid;
                final amountPaid = _isCredit ? 0.0 : widget.total;
                final name = _customerNameController.text.trim();
                final phone = _customerPhoneController.text.trim();
                final note = _noteController.text.trim();

                widget.onSubmit(
                  amountPaid,
                  status,
                  name.isEmpty ? null : name,
                  phone.isEmpty ? null : phone,
                  note.isEmpty ? null : note,
                );
              },
              child: Text(
                _isCredit ? 'Record as Credit' : 'Complete Sale',
                style: AppType.label.copyWith(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MethodCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _MethodCard({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryContainer : AppColors.surface2,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: selected ? AppColors.primary : AppColors.textMuted,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: AppType.label.copyWith(
                  color: selected ? AppColors.primary : AppColors.textBody,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
