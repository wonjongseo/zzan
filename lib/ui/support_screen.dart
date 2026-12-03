import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/l10n.dart';
import '../core/support_email.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key, required this.bug});
  final bool bug;

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  static const _channel = MethodChannel('com.zzan/support');
  final _form = GlobalKey<FormState>();
  final _subject = TextEditingController();
  final _message = TextEditingController();
  bool _opening = false;
  bool _failed = false;

  String get title => widget.bug
      ? tx('버그 신고', '不具合報告', 'Report a bug')
      : tx('문의하기', 'お問い合わせ', 'Contact us');

  String get subject => '[ZZAN · ${widget.bug ? "BUG" : "SUPPORT"}] ${_subject.text.trim()}';
  String get body => _message.text.trim();

  void notify(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> openMail() async {
    if (_opening || !(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() { _opening = true; _failed = false; });
    bool opened = false;
    try {
      opened = await _channel.invokeMethod<bool>('openEmail', supportMailto(subject, body)) ?? false;
    } on PlatformException {
      opened = false;
    } on MissingPluginException {
      opened = false;
    }
    if (!mounted) return;
    setState(() { _opening = false; _failed = !opened; });
    if (opened) {
      notify(tx('메일 앱에서 내용을 확인하고 직접 보내주세요.', 'メールアプリで内容を確認して送信してください。', 'Review and send the message in your mail app.'));
    }
  }

  Future<void> copy(String value) async {
    try {
      await Clipboard.setData(ClipboardData(text: value));
      if (mounted) notify(tx('복사했어요.', 'コピーしました。', 'Copied.'));
    } on PlatformException {
      if (mounted) notify(tx('복사하지 못했어요. 텍스트를 직접 선택해 주세요.', 'コピーできませんでした。テキストを選択してください。', 'Could not copy. Select the text manually.'));
    }
  }

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: SafeArea(
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Text(tx('개발자에게 직접 의견을 보내주세요.', '開発者に直接ご意見をお送りください。', 'Send feedback directly to the developer.'), style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(tx('작성 내용은 메일 앱에서 직접 전송할 때만 전달됩니다. 개인정보나 비밀번호는 적지 마세요.', '内容はメールアプリで送信した場合のみ届きます。個人情報やパスワードは記入しないでください。', 'Your message is sent only when you send it in your mail app. Do not include passwords or personal information.')),
            const SizedBox(height: 16),
            Card(child: ListTile(
              title: Text(tx('받는 사람', '宛先', 'Recipient')),
              subtitle: const SelectableText(supportEmail),
              trailing: IconButton(
                tooltip: tx('메일 주소 복사', 'メールアドレスをコピー', 'Copy email address'),
                onPressed: () => copy(supportEmail),
                icon: const Icon(Icons.copy),
              ),
            )),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('support-subject'),
              controller: _subject,
              maxLength: 100,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(labelText: tx('제목', '件名', 'Subject')),
              validator: (v) => v == null || v.trim().isEmpty
                  ? tx('제목을 입력해주세요.', '件名を入力してください。', 'Enter a subject.')
                  : null,
            ),
            const SizedBox(height: 12),
            if (widget.bug)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(tx('어떤 게임 또는 화면인지, 오류가 발생한 순서, 기대한 동작과 실제 동작, 기기 및 OS 버전을 알려주시면 도움이 됩니다.', 'ゲーム・画面名、再現手順、期待した動作と実際の動作、端末・OSバージョンがあると助かります。', 'Please include the game or screen, steps to reproduce, expected and actual behavior, and your device and OS version if known.')),
              ),
            TextFormField(
              key: const ValueKey('support-message'),
              controller: _message,
              minLines: 6,
              maxLines: 12,
              maxLength: 2000,
              keyboardType: TextInputType.multiline,
              decoration: InputDecoration(
                labelText: tx('내용', '内容', 'Message'),
                alignLabelWithHint: true,
                hintText: widget.bug
                    ? tx('오류 상황을 적어주세요.', '不具合の状況を記入してください。', 'Describe the issue.')
                    : tx('문의 또는 제안 내용을 적어주세요.', 'お問い合わせ・ご提案を記入してください。', 'Describe your question or suggestion.'),
              ),
              validator: (v) => v == null || v.trim().isEmpty
                  ? tx('내용을 입력해주세요.', '内容を入力してください。', 'Enter a message.')
                  : null,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const ValueKey('support-open-mail'),
              onPressed: _opening ? null : openMail,
              icon: const Icon(Icons.mail_outline),
              label: Text(tx('메일 앱 열기', 'メールアプリを開く', 'Open mail app')),
            ),
            if (_failed)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(tx('메일 앱을 열 수 없어요. 아래에서 문의 내용을 복사한 후 Gmail 등에서 직접 보내주세요.', 'メールアプリを開けません。下から内容をコピーし、Gmailなどから送信してください。', 'No mail app could be opened. Copy your message below and send it using Gmail or another mail service.')),
              ),
            OutlinedButton.icon(
              key: const ValueKey('support-copy'),
              onPressed: () {
                if (_form.currentState?.validate() ?? false) {
                  copy('${tx("받는 사람", "宛先", "To")}: $supportEmail\n${tx("제목", "件名", "Subject")}: $subject\n\n$body');
                }
              },
              icon: const Icon(Icons.copy),
              label: Text(tx('문의 내용 복사', '問い合わせ内容をコピー', 'Copy message')),
            ),
          ],
        ),
      ),
    ),
  );
}
