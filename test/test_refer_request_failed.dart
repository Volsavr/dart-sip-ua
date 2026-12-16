import 'package:sip_ua/src/constants.dart' as DartSIP_C;
import 'package:sip_ua/src/event_manager/refer_events.dart';
import 'package:test/test.dart';

List<void Function()> testFunctions = <void Function()>[
  () => test('ReferRequestFailed: carries the cause constant (PHAP-619)', () {
        // cause was declared ErrorCause? while every emitter in
        // ReferSubscriber passes one of these String constants through a
        // dynamic parameter, so each REFER failure threw
        // "type 'String' is not a subtype of type 'ErrorCause?'" instead of
        // reporting the rejection - the transfer silently looked successful.
        for (String cause in <String>[
          DartSIP_C.CausesType.REJECTED,
          DartSIP_C.CausesType.CONNECTION_ERROR,
          DartSIP_C.CausesType.REQUEST_TIMEOUT,
          DartSIP_C.CausesType.DIALOG_ERROR,
        ]) {
          EventReferRequestFailed event =
              EventReferRequestFailed(response: null, cause: cause);
          expect(event.cause, cause);
        }
      }),
  () => test('ReferRequestFailed: Rejected maps to 403/603', () {
        expect(DartSIP_C.CausesType.REJECTED, 'Rejected');
        expect(DartSIP_C.SIP_ERROR_CAUSES[DartSIP_C.Causes.REJECTED],
            <int>[403, 603]);
      })
];

void main() {
  for (Function func in testFunctions) {
    func();
  }
}
