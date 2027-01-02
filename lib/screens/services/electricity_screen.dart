import 'package:flutter/material.dart';
import '../../core/utils/snackbar_utils.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../providers/wallet_provider.dart';
import '../../services/api_service.dart';

class ElectricityScreen extends StatefulWidget {
  const ElectricityScreen({Key? key}) : super(key: key);

  @override
  State<ElectricityScreen> createState() => _ElectricityScreenState();
}

class _ElectricityScreenState extends State<ElectricityScreen> {
  bool _isLoading = false;
  bool _isVerifying = false;
  bool _meterVerified = false;
  String? _selectedProvider;
  String _verifiedName = '';
  String _meterType = 'prepaid';
  String? _electricityToken; // token returned after successful payment


  final _accountController = TextEditingController(); // meter number
  final _amountController = TextEditingController(); // amount
  final _phoneController = TextEditingController(); // contact phone

  final List<String> _electricityProviders = [
    'Jos Electricity (JED)',
    'Eko Electricity (EKEDC)',
    'Ikeja Electricity (IKEDC)',
    'Kano Electricity (KEDCO)',
    'Port Harcourt (PHED)',
    'Abuja Electricity (AEDC)',
    'Ibadan Electricity (IBEDC)',
    'Enugu Electricity (EEDC)',
    'Kaduna Electricity (KAEDCO)',
  ];

  @override
  void initState() {
    super.initState();
    _selectedProvider = _electricityProviders.first;
  }

  @override
  void dispose() {
    _accountController.dispose();
    _amountController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  // ─── Meter verification ───────────────────────────────────────────────────

  Future<void> _verifyMeter() async {
    final meterNum = _accountController.text.trim();
    if (meterNum.isEmpty || _selectedProvider == null) return;

    setState(() {
      _isVerifying = true;
      _meterVerified = false;
      _verifiedName = '';
    });
    try {
      final info = await ApiService.verifyMeter(
        provider: _selectedProvider!,
        meterNumber: meterNum,
        meterType: _meterType,
      );
      if (!mounted) return;
      final result = info['info'];
      // Older backend builds pass VTPass rejections through as HTTP 200 with an
      // `error` field, so only trust a payload that has no error flag.
      final error = result is Map ? result['error'] : null;
      if ((error != null && error.toString().isNotEmpty) ||
          (result is Map && result['WrongBillersCode'] == true)) {
        setState(() => _isVerifying = false);
        _showError(error?.toString() ?? 'Meter number could not be verified');
        return;
      }
      final name = (result is Map
              ? (result['Customer_Name'] ?? result['name'] ?? '')
              : '')
          .toString()
          .trim();
      setState(() {
        _verifiedName = name;
        _meterVerified = true;
        _isVerifying = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isVerifying = false);
      _showError(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  // ─── Payment handler ─────────────────────────────────────────────────────

  void _handlePayment() async {
    final account = _accountController.text.trim();
    final phone = _phoneController.text.trim();

    if (account.isEmpty) {
      _showError('Please enter your meter number');
      return;
    }
    if (!_meterVerified) {
      _showError('Please verify your meter number first to ensure it is correct');
      return;
    }
    if (phone.isEmpty || phone.length < 10) {
      _showError('Please enter a valid phone number');
      return;
    }

    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount < 500) {
      _showError('Minimum electricity payment is ₦500');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final result = await context.read<WalletProvider>().payElectricity(
            provider: _selectedProvider!,
            meterNumber: account,
            meterType: _meterType,
            amount: amount,
            phone: phone,
          );

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (result['success'] == true) {
        // Extract token from various possible response keys
        final token = result['token'] ??
            result['data']?['token'] ??
            result['data']?['Token'] ??
            result['Token'] ??
            result['purchased_code'] ??
            result['data']?['purchased_code'] ??
            '';
        // Extract units from various possible response keys
        final units = result['units'] ??
            result['data']?['units'] ??
            result['data']?['Units'] ??
            result['Units'] ??
            result['creditToken'] ??
            result['data']?['creditToken'] ??
            '';
        _showReceiptDialog(
          amount: amount,
          meterNumber: account,
          customerName: _verifiedName,
          provider: _selectedProvider!,
          token: token.toString(),
          units: units.toString(),
        );
      } else {
        _showError(result['error'] ?? 'Payment failed');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _showReceiptDialog({
    required double amount,
    required String meterNumber,
    required String customerName,
    required String provider,
    required String token,
    required String units,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 56),
              const SizedBox(height: 12),
              const Text('Payment Successful!',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.softFill(ctx),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _receiptRow('Provider', provider),
                    if (customerName.isNotEmpty)
                      _receiptRow('Customer', customerName),
                    _receiptRow('Meter No.', meterNumber),
                    _receiptRow('Amount', '₦${amount.toStringAsFixed(0)}'),
                    if (units.isNotEmpty && units != 'null') ...[
                      const Divider(height: 20),
                      const Text('Electricity Units',
                          style: TextStyle(fontSize: 12, color: Colors.grey)),
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.blue.shade200),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.bolt, color: Colors.amber, size: 22),
                            const SizedBox(width: 8),
                            Text(
                              units.toLowerCase().contains('kwh')
                                  ? units
                                  : '$units kWh',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (token.isNotEmpty) ...[
                      const Divider(height: 20),
                      const Text('Electricity Token',
                          style: TextStyle(fontSize: 12, color: Colors.grey)),
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.green.shade300),
                        ),
                        child: SelectableText(
                          token,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 3,
                            color: Colors.black87,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text('Enter this token on your meter',
                          style: TextStyle(fontSize: 11, color: Colors.grey),
                          textAlign: TextAlign.center),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryDark,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.pop(context);
                  },
                  child: const Text('Done', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _receiptRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey)),
          Flexible(
            child: Text(value,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }

  void _showError(String msg) {
    AppSnackBar.showError(context, msg);
  }

  void _showSuccess(String msg) {
    AppSnackBar.showSuccess(context, msg);
  }

  void _showProviderPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.45,
        maxChildSize: 0.7,
        builder: (_, ctrl) => Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 12),
            Text('Select Provider', style: AppTextStyles.subtitle),
            const Divider(),
            Expanded(
              child: ListView(
                controller: ctrl,
                children: _electricityProviders
                    .map((p) => ListTile(
                          title: Text(p, style: AppTextStyles.body),
                          leading: _selectedProvider == p
                              ? Icon(Icons.check_circle,
                                  color: AppColors.accent(context))
                              : const Icon(Icons.circle_outlined,
                                  color: Colors.grey),
                          onTap: () {
                            setState(() {
                              _selectedProvider = p;
                              _accountController.clear();
                              _meterVerified = false;
                              _verifiedName = '';
                            });
                            Navigator.pop(context);
                          },
                        ))
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Electricity',
            style: AppTextStyles.headlineLight.copyWith(fontSize: 18)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Provider selector
            Text('Select Provider', style: AppTextStyles.subtitle),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: _showProviderPicker,
              child: _buildDropdown(_selectedProvider ?? 'Choose a provider'),
            ),
            const SizedBox(height: 16),

            // Meter number
            CustomTextField(
              label: 'Meter Number',
              hint: 'Enter meter number',
              controller: _accountController,
              keyboardType: TextInputType.number,
              onChanged: (_) {
                if (_meterVerified) {
                  setState(() {
                    _meterVerified = false;
                    _verifiedName = '';
                  });
                }
              },
            ),

            // Meter verification block
            const SizedBox(height: 12),
            if (!_meterVerified)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _isVerifying ? null : _verifyMeter,
                  icon: _isVerifying
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.verified_user_outlined, size: 18),
                  label: Text(_isVerifying ? 'Verifying Meter...' : 'Verify Meter Number'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    foregroundColor: AppColors.accent(context),
                    side: BorderSide(color: AppColors.accent(context), width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.successFill(context),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.successBorder(context)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: Colors.green),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Meter Verified', style: TextStyle(fontSize: 12, color: AppColors.successText(context))),
                          const SizedBox(height: 2),
                          Text(
                              _verifiedName.isEmpty
                                  ? 'Meter number confirmed'
                                  : _verifiedName,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit, size: 18, color: Colors.grey),
                      onPressed: () => setState(() {
                        _meterVerified = false;
                        _verifiedName = '';
                      }),
                    )
                  ],
                ),
              ),
            const SizedBox(height: 16),

            // Meter type toggle
            Text('Meter Type',
                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildMeterTypeChip('prepaid', 'Prepaid'),
                const SizedBox(width: 12),
                _buildMeterTypeChip('postpaid', 'Postpaid'),
              ],
            ),
            const SizedBox(height: 16),

            // Amount
            CustomTextField(
              label: 'Amount (₦)',
              hint: 'Min. ₦500',
              controller: _amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 16),

            // Phone number
            CustomTextField(
              label: 'Contact Phone Number',
              hint: '08012345678',
              controller: _phoneController,
              keyboardType: TextInputType.phone,
            ),

            const SizedBox(height: 16),
            // VTPass indicator
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.withOpacity(0.3)),
              ),
              child: Row(children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                      color: Colors.green, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Powered by VTPass — Real payment processing',
                    style: AppTextStyles.bodySecondary
                        .copyWith(color: AppColors.successText(context), fontSize: 12),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 24),

            // Pay button bar
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primaryDark,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Total Amount',
                          style: AppTextStyles.bodySecondary
                              .copyWith(color: Colors.white70, fontSize: 12)),
                      const SizedBox(height: 2),
                      Text(
                        '₦${_amountController.text.isEmpty ? '0' : _amountController.text}',
                        style: AppTextStyles.headline1
                            .copyWith(color: Colors.white, fontSize: 20),
                      ),
                    ],
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primaryDark,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: _isLoading ? null : _handlePayment,
                    child: _isLoading
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                                color: AppColors.primaryDark, strokeWidth: 2),
                          )
                        : const Text('Pay Now',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMeterTypeChip(String value, String label) {
    final isSelected = _meterType == value;
    return GestureDetector(
      onTap: () => setState(() {
        if (_meterType != value) {
          _meterType = value;
          _meterVerified = false;
          _verifiedName = '';
        }
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accent(context) : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(20),
          border: isSelected ? null : Border.all(color: AppColors.softBorder(context)),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected
                ? (AppColors.isDark(context) ? const Color(0xFF042F2E) : Colors.white)
                : (AppColors.isDark(context) ? Colors.white70 : Colors.grey),
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown(String hint) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(hint,
                style: AppTextStyles.bodySecondary,
                overflow: TextOverflow.ellipsis),
          ),
          const Icon(Icons.arrow_drop_down, color: Colors.grey),
        ],
      ),
    );
  }
}
