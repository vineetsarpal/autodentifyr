import 'package:autodentifyr/models/damage_names.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('damageName reads like plain words', () {
    expect(damageName('front-bumper-dent'), 'Front bumper dent');
    expect(damageName('doorouter-dent'), 'Door outer dent');
    expect(damageName('Quaterpanel-Dent'), 'Quarter panel dent');
    expect(damageName('dent'), 'Dent');
    expect(damageName(' '), 'Unknown');
  });

  test('damageQuestion only names a damage it can phrase', () {
    expect(damageQuestion('front-bumper-dent'), 'Is this a dent?');
    expect(damageQuestion('Dent'), 'Is this a dent?');
    expect(damageQuestion('scratch'), 'Is this a scratch?');
    expect(damageQuestion('headlight-damage'), 'Is this damage?');
    expect(damageQuestion('crease'), 'Is this damage?');
    expect(damageQuestion('accident'), 'Is this damage?');
    expect(damageQuestion(null), 'What damage is this?');
    expect(damageQuestion('  '), 'What damage is this?');
  });
}
