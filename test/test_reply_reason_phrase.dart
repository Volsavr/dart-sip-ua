import 'package:sip_ua/src/parser.dart' as parser;
import 'package:sip_ua/src/sip_message.dart';
import 'package:sip_ua/src/transactions/transaction_base.dart';
import 'package:test/test.dart';

/// Captures the response reply() hands to the server transaction, instead of
/// sending it, so the built status line can be asserted.
class _CapturingTransaction extends TransactionBase {
  int? code;
  IncomingMessage? captured;

  @override
  void receiveResponse(int status_code, IncomingMessage response,
      [void Function()? onSuccess, void Function()? onFailure]) {
    code = status_code;
    captured = response;
    onSuccess?.call();
  }

  @override
  void onTransportError() {}

  @override
  void send() {}
}

IncomingRequest _byeRequest() {
  // A BYE is the request whose dropped reply left the call up app-side.
  const String raw = 'BYE sip:alice@example.com SIP/2.0\r\n'
      'Via: SIP/2.0/WS df7jal23ls0d.invalid;branch=z9hG4bKreason\r\n'
      'Max-Forwards: 69\r\n'
      'To: <sip:alice@example.com>;tag=totag\r\n'
      'From: <sip:bob@example.com>;tag=fromtag\r\n'
      'Call-ID: reasonphrasecallid\r\n'
      'CSeq: 1 BYE\r\n'
      'Content-Length: 0\r\n'
      '\r\n';

  IncomingMessage? message = parser.parseMessage(raw, null);
  return message as IncomingRequest;
}

List<void Function()> testFunctions = <void Function()>[
  () => test('reply: a reason phrase is sent, not rejected (PHAP-683)', () {
        // The fork used to throw TypeError for any non-null reason, so every
        // reply carrying a phrase threw before emitting a byte: no response
        // reached the peer, and the rest of the request branch was skipped -
        // on BYE that meant _ended() never ran and the call stayed up.
        IncomingRequest request = _byeRequest();
        _CapturingTransaction transaction = _CapturingTransaction();
        request.server_transaction = transaction;

        expect(() => request.reply(403, 'Wrong Status'), returnsNormally);

        expect(transaction.code, 403);
        expect(transaction.captured, isNotNull);
        expect(
            transaction.captured!.data, startsWith('SIP/2.0 403 Wrong Status'));
      }),
  () => test('reply: no reason falls back to the standard phrase', () {
        IncomingRequest request = _byeRequest();
        _CapturingTransaction transaction = _CapturingTransaction();
        request.server_transaction = transaction;

        request.reply(200);

        expect(transaction.code, 200);
        expect(transaction.captured!.data, startsWith('SIP/2.0 200 OK'));
      }),
  () => test('reply: an out-of-range status code is still rejected', () {
        IncomingRequest request = _byeRequest();
        request.server_transaction = _CapturingTransaction();

        expect(() => request.reply(99), throwsA(isA<Error>()));
        expect(() => request.reply(700), throwsA(isA<Error>()));
      })
];

void main() {
  for (Function func in testFunctions) {
    func();
  }
}
