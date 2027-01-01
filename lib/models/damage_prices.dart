/// Fixed rough repair prices in dollars, by the detector's damage type.
///
/// The only price list in the app: Photo Analysis and Live Detection share it.
const damagePrices = <String, double>{
  'front-windscreen-damage': 650,
  'headlight-damage': 350,
  'rear-windscreen-damage': 550,
  'runningboard-damage': 400,
  'sidemirror-damage': 250,
  'taillight-damage': 300,
  'bonnet-dent': 450,
  'boot-dent': 450,
  'doorouter-dent': 500,
  'fender-dent': 350,
  'front-bumper-dent': 400,
  'quaterpanel-dent': 550,
  'rear-bumper-dent': 400,
  'roof-dent': 750,
};

/// Null when this type of damage has no fixed price.
double? damagePriceOf(String damageType) =>
    damagePrices[damageType.toLowerCase()];
