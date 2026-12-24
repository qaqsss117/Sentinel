import 'package:flutter/material.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/xboard/domain/domain.dart';
import 'package:fl_clash/xboard/features/connection/widgets/service_page_theme.dart';
import 'package:fl_clash/xboard/features/connection/widgets/style.dart';

/// 支付方式选择对话框
class PaymentMethodSelectorDialog extends StatefulWidget {
  final List<DomainPaymentMethod> paymentMethods;
  final DomainPaymentMethod? selectedMethod;

  const PaymentMethodSelectorDialog({
    super.key,
    required this.paymentMethods,
    this.selectedMethod,
  });

  @override
  State<PaymentMethodSelectorDialog> createState() =>
      _PaymentMethodSelectorDialogState();

  /// 显示支付方式选择对话框
  static Future<DomainPaymentMethod?> show(
    BuildContext context, {
    required List<DomainPaymentMethod> paymentMethods,
    DomainPaymentMethod? selectedMethod,
  }) async {
    return await showDialog<DomainPaymentMethod>(
      context: context,
      builder: (context) => PaymentMethodSelectorDialog(
        paymentMethods: paymentMethods,
        selectedMethod: selectedMethod,
      ),
    );
  }
}

class _PaymentMethodSelectorDialogState
    extends State<PaymentMethodSelectorDialog> {
  DomainPaymentMethod? _selectedMethod;

  @override
  void initState() {
    super.initState();
    _selectedMethod = widget.selectedMethod;
  }

  @override
  Widget build(BuildContext context) {
    return ServicePageTheme(
      child: Builder(
        builder: (context) {
          final p = context.palette;
          return AlertDialog(
            title: Text(
              AppLocalizations.of(context).xboardSelectPaymentMethod,
              style: p.type(18, bold: true),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: widget.paymentMethods.length,
                separatorBuilder: (context, index) =>
                    Divider(height: 1, color: p.border),
                itemBuilder: (context, index) {
                  final method = widget.paymentMethods[index];
                  final isSelected = _selectedMethod?.id == method.id;

                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    tileColor: isSelected ? p.tint : null,
                    leading: method.iconUrl != null &&
                            method.iconUrl!.isNotEmpty
                        ? Image.network(
                            method.iconUrl!,
                            width: 32,
                            height: 32,
                            errorBuilder: (context, error, stackTrace) {
                              return Icon(Icons.payment, size: 32, color: p.accent);
                            },
                          )
                        : Icon(Icons.payment, size: 32, color: p.accent),
                    title: Text(
                      method.name,
                      style: p.type(
                        14,
                        bold: isSelected,
                        color: isSelected ? p.accent : p.text,
                      ),
                    ),
                    subtitle: method.feePercentage > 0
                        ? Text(
                            '${AppLocalizations.of(context).xboardHandlingFee}: ${method.feePercentage.toStringAsFixed(1)}%',
                            style: p.type(12, color: p.secondary),
                          )
                        : null,
                    trailing: Radio<int>(
                      value: method.id,
                      groupValue: _selectedMethod?.id,
                      onChanged: (value) {
                        setState(() {
                          _selectedMethod = method;
                        });
                      },
                    ),
                    onTap: () {
                      setState(() {
                        _selectedMethod = method;
                      });
                    },
                  );
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  AppLocalizations.of(context).cancel,
                  style: p.type(13, color: p.secondary),
                ),
              ),
              FilledButton(
                onPressed: _selectedMethod == null
                    ? null
                    : () => Navigator.of(context).pop(_selectedMethod),
                child: Text(AppLocalizations.of(context).confirm),
              ),
            ],
          );
        },
      ),
    );
  }
}
