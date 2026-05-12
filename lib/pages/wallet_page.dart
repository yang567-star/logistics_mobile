import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:logistics_mobile/utils/dio_util.dart';

class WalletPage extends StatefulWidget {
  const WalletPage({super.key});

  @override
  State<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends State<WalletPage> {
  double? balance;
  bool loading = true;
  final amountController = TextEditingController();
  final accountController = TextEditingController();
  List<Map<String, dynamic>> records = [];
  bool recordsLoading = false;

  @override
  void initState() {
    super.initState();
    _loadBalance();
    _loadRecords();
  }

  Future<void> _loadBalance() async {
    setState(() => loading = true);
    try {
      final response = await DioUtil.get('/order/wallet/balance');
      if (response.data['code'] == 200 && mounted) {
        setState(() {
          balance = (response.data['data']['balance'] as num?)?.toDouble() ?? 0.0;
        });
      }
    } catch (e) {}
    setState(() => loading = false);
  }

  Future<void> _loadRecords() async {
    setState(() => recordsLoading = true);
    try {
      final response = await DioUtil.get('/order/wallet/records');
      if (response.data['code'] == 200 && mounted) {
        setState(() {
          records = List<Map<String, dynamic>>.from(response.data['data'] ?? []);
        });
      }
    } catch (e) {}
    setState(() => recordsLoading = false);
  }

  bool _validateBankCard(String cardNo) {
    final raw = cardNo.replaceAll(' ', '');
    if (raw.length < 16 || raw.length > 19) return false;
    return RegExp(r'^[0-9]+$').hasMatch(raw);
  }

  String? _getBankName(String cardNo) {
    if (cardNo.isEmpty) return null;
    final prefix = cardNo.substring(0, 6);
    const banks = {
      '622202': '工商银行', '621558': '工商银行', '622200': '工商银行',
      '622848': '农业银行', '621792': '农业银行', '622827': '农业银行',
      '622700': '建设银行', '621700': '建设银行', '623668': '建设银行',
      '622588': '招商银行', '621483': '招商银行', '622598': '招商银行',
      '622258': '中国银行', '621285': '中国银行', '622760': '中国银行',
      '621226': '交通银行', '622262': '交通银行', '622260': '交通银行',
      '622155': '民生银行', '622622': '民生银行',
      '622689': '浦发银行', '622570': '浦发银行',
      '622166': '兴业银行', '622309': '兴业银行',
      '622210': '中信银行', '621771': '中信银行',
      '622888': '邮储银行', '621799': '邮储银行',
      '623058': '平安银行', '622298': '平安银行',
      '622280': '光大银行', '622658': '光大银行',
    };
    return banks[prefix] ?? '未知银行';
  }

  Future<void> _withdraw() async {
    final amountText = amountController.text.trim();
    if (amountText.isEmpty || double.tryParse(amountText) == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请输入有效金额')));
      return;
    }

    final amount = double.parse(amountText);
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('提现金额必须大于0')));
      return;
    }

    if ((balance ?? 0) < amount) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('余额不足，当前可提现: ¥${balance?.toStringAsFixed(2)}')));
      return;
    }

    final account = accountController.text.replaceAll(' ', '');
    if (account.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请输入银行卡号')));
      return;
    }
    if (!_validateBankCard(account)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('银行卡号格式不正确，请检查后重新输入')));
      return;
    }

    final bankName = _getBankName(account);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(children: [
          Icon(Icons.info_outline, color: Colors.purple),
          SizedBox(width: 8),
          Text('确认提现'),
        ]),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          _buildInfoRow('提现金额', '¥$amountText'),
          const SizedBox(height: 8),
          _buildInfoRow('到账银行', bankName ?? ''),
          const SizedBox(height: 8),
          _buildInfoRow('银行卡号', '${account.substring(0, 4)} **** **** ${account.substring(account.length - 4)}'),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(8)),
            child: Row(children: [
              Icon(Icons.warning_amber_rounded, size: 16, color: Colors.orange.shade800),
              const SizedBox(width: 6),
              Expanded(child: Text('预计1-3个工作日到账（模拟），提交后不可撤销', style: TextStyle(fontSize: 12, color: Colors.orange.shade800))),
            ]),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('取消')),
          ElevatedButton(
            onPressed: () { Navigator.pop(dialogContext); _doWithdraw(amount, account); },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, foregroundColor: Colors.white),
            child: const Text('确认提交'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 80, child: Text(label, style: TextStyle(fontSize: 13, color: Colors.grey[600]))),
      Expanded(child: Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500))),
    ]);
  }

  Future<void> _doWithdraw(double amount, String account) async {
    try {
      final response = await DioUtil.post('/order/wallet/withdraw', data: {
        'amount': amount,
        'account': account,
      });

      if (response.data['code'] == 200 && mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.green.shade50, shape: BoxShape.circle),
                child: Icon(Icons.check_circle, size: 56, color: Colors.green.shade600),
              ),
              const SizedBox(height: 16),
              const Text('提现申请已提交！', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('¥${amount.toStringAsFixed(2)}', style: TextStyle(fontSize: 14, color: Colors.grey[600])),
              Text('预计1-3个工作日到账', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () { Navigator.pop(context); _loadBalance(); _loadRecords(); },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, foregroundColor: Colors.white),
                  child: const Text('确定'),
                ),
              ),
            ]),
          ),
        );
        amountController.clear();
        accountController.clear();
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(response.data['msg'] ?? '提现失败')));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('网络异常：$e')));
      }
    }
  }

  @override
  void dispose() {
    amountController.dispose();
    accountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('我的钱包'), centerTitle: true, elevation: 0, backgroundColor: Colors.white, foregroundColor: Colors.black87),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: () async { await _loadBalance(); await _loadRecords(); },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF5C6BC0), Color(0xFF3949AB)]),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: const Color(0xFF3949AB).withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))],
              ),
              child: Column(children: [
                Row(children: [
                  Icon(Icons.account_balance_wallet, color: Colors.white.withOpacity(0.8), size: 20),
                  const SizedBox(width: 6),
                  Text('账户余额（元）', style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 13)),
                ]),
                const SizedBox(height: 12),
                Text('${balance?.toStringAsFixed(2) ?? '0.00'}', style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(height: 8),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.shield, size: 14, color: Colors.white.withOpacity(0.6)),
                  const SizedBox(width: 4),
                  Text('资金安全由平台保障', style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 11)),
                ]),
              ]),
            ),
            const SizedBox(height: 24),

            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(Icons.payment, color: Colors.orange.shade700, size: 20),
                    const SizedBox(width: 8),
                    const Text('申请提现', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const Spacer(),
                    Text('可提现: ¥${balance?.toStringAsFixed(2) ?? '0.00'}', style: TextStyle(fontSize: 13, color: Colors.grey[600], fontWeight: FontWeight.w500)),
                  ]),
                  const Divider(height: 20),
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))],
                    decoration: InputDecoration(
                      labelText: '提现金额',
                      prefixText: '¥ ',
                      suffixIcon: IconButton(icon: const Icon(Icons.maximize), tooltip: '全部提现', onPressed: () { amountController.text = balance?.toStringAsFixed(2) ?? ''; }),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ValueListenableBuilder(
                    valueListenable: accountController,
                    builder: (context, _, __) {
                      final raw = accountController.text.replaceAll(' ', '');
                      String display = '';
                      for (int i = 0; i < raw.length; i++) {
                        if (i > 0 && i % 4 == 0) display += ' ';
                        display += raw[i];
                      }
                      final bankName = raw.length >= 6 ? _getBankName(raw) : null;
                      return TextField(
                        controller: accountController,
                        keyboardType: TextInputType.text,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(19),
                          _BankCardFormatter(),
                        ],
                        decoration: InputDecoration(
                          labelText: '银行卡号 *',
                          hintText: '请输入银行卡号',
                          prefixIcon: const Icon(Icons.credit_card),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          counterText: '${raw.length}/19',
                          suffixIcon: raw.length >= 6 && bankName != null
                              ? Tooltip(message: bankName, child: Container(padding: const EdgeInsets.symmetric(horizontal: 8), margin: const EdgeInsets.only(bottom: 16), decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(4)), child: Text(bankName, style: TextStyle(fontSize: 10, color: Colors.blue[800]))))
                              : null,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton.icon(
                      onPressed: _withdraw,
                      icon: const Icon(Icons.send_to_mobile, size: 18),
                      label: const Text('确认提现'),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                    ),
                  ),
                ]),
              ),
            ),

            const SizedBox(height: 24),
            _buildRecordsSection(),

            const SizedBox(height: 24),
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
              child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [Icon(Icons.info_outline, size: 16, color: Colors.blue[700]), const SizedBox(width: 6), const Text('说明', style: TextStyle(fontWeight: FontWeight.bold))]),
                const SizedBox(height: 10),
                ..._buildTips().map((t) => Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('• ', style: TextStyle(color: Colors.grey[600], height: 1.5)),
                  Expanded(child: Text(t, style: TextStyle(color: Colors.grey[600], fontSize: 12, height: 1.5))),
                ]))),
              ])),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecordsSection() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.receipt_long, size: 18, color: Colors.purple.shade700),
            const SizedBox(width: 8),
            const Text('提现记录', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const Spacer(),
            if (!recordsLoading)
              Text('共${records.length}笔', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
            if (recordsLoading) SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 1.5, color: Colors.grey[500])),
          ]),
          const Divider(height: 16),
          if (records.isEmpty && !recordsLoading)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Column(children: [
                  Icon(Icons.receipt_long_outlined, size: 40, color: Colors.grey[300]),
                  const SizedBox(height: 8),
                  Text('暂无提现记录', style: TextStyle(color: Colors.grey[400], fontSize: 13)),
                ]),
              ),
            )
          else
            ...records.asMap().entries.map((entry) {
              final r = entry.value;
              final isIncome = r['type'] == 'income';
              final double amt = (r['amount'] as num?)?.toDouble() ?? 0;
              return InkWell(
                onTap: () {},
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isIncome ? Colors.green.shade50 : Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: (isIncome ? Colors.green : Colors.orange).withOpacity(0.15), shape: BoxShape.circle),
                      child: Icon(isIncome ? Icons.arrow_downward : Icons.arrow_upward, size: 18, color: isIncome ? Colors.green : Colors.orange),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(r['desc'] ?? (isIncome ? '运输收入' : '提现申请'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 2),
                      Text(r['time'] ?? '', style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                    ])),
                    Text('${isIncome ? '+' : '-'}¥${amt.toStringAsFixed(2)}', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: isIncome ? Colors.green : Colors.orange)),
                  ]),
                ),
              );
            }).toList(),
        ]),
      ),
    );
  }

  List<String> _buildTips() => [
    '货主支付订单后，运费自动进入司机钱包',
    '银行卡号需为16-19位纯数字，请仔细核对',
    '提现为模拟操作，实际不发生真实转账',
    '正式上线后对接微信支付/支付宝接口即可实现真实支付',
    '提现申请提交后预计1-3个工作日到账',
  ];
}

class _BankCardFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    String raw = newValue.text.replaceAll(' ', '');
    if (raw.isEmpty) {
      return const TextEditingValue(text: '', selection: TextSelection.collapsed(offset: 0));
    }

    int oldRawLen = oldValue.text.replaceAll(' ', '').length;
    int newRawLen = raw.length;
    int oldSel = oldValue.selection.baseOffset;
    int oldFormattedSel = oldValue.selection.baseOffset;

    int oldSpaceCountBefore = _countSpacesBefore(oldValue.text, oldFormattedSel);
    int selInOldRaw = oldFormattedSel - oldSpaceCountBefore;
    if (selInOldRaw < 0) selInOldRaw = 0;
    if (selInOldRaw > oldRawLen) selInOldRaw = oldRawLen;

    int selInNewRaw;
    if (newRawLen > oldRawLen) {
      selInNewRaw = selInOldRaw + (newRawLen - oldRawLen);
      if (selInNewRaw > newRawLen) selInNewRaw = newRawLen;
    } else if (newRawLen < oldRawLen) {
      int deleted = oldRawLen - newRawLen;
      selInNewRaw = selInOldRaw - deleted;
      if (selInNewRaw < 0) selInNewRaw = 0;
    } else {
      selInNewRaw = selInOldRaw;
    }
    if (selInNewRaw > newRawLen) selInNewRaw = newRawLen;

    StringBuffer buffer = StringBuffer();
    for (int i = 0; i < raw.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(raw[i]);
    }
    String formatted = buffer.toString();

    int spaceCountBefore = selInNewRaw ~/ 4;
    int newSel = selInNewRaw + spaceCountBefore;
    if (newSel > formatted.length) newSel = formatted.length;
    if (newSel < 0) newSel = 0;

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: newSel),
    );
  }

  int _countSpacesBefore(String text, int pos) {
    int count = 0;
    for (int i = 0; i < pos && i < text.length; i++) {
      if (text[i] == ' ') count++;
    }
    return count;
  }
}
