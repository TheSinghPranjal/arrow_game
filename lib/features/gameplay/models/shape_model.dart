enum ShapeType {
  heart('Heart'),
  diamond('Diamond'),
  square('Square'),
  rectangle('Rectangle'),
  oval('Oval'),
  circle('Circle'),
  star('Star'),
  triangle('Triangle'),
  hexagon('Hexagon'),
  pentagon('Pentagon'),
  butterfly('Butterfly'),
  shield('Shield'),
  flower('Flower'),
  crescent('Crescent'),
  cloud('Cloud'),
  leaf('Leaf'),
  cross('Cross'),
  arrow('Arrow'),
  spiral('Spiral'),
  doubleHeart('Double Heart'),
  doubleDiamond('Double Diamond'),
  tiers('Tiers'),
  // Picture silhouettes (levels 151+). Odd variants are mirrored; variants
  // 2–3 add interior details (windows, eyes, …).
  house('House'),
  car('Car'),
  elephant('Elephant'),
  teddy('Teddy'),
  cat('Cat'),
  fish('Fish'),
  tree('Tree'),
  mushroom('Mushroom'),
  bell('Bell'),
  rocket('Rocket'),
  apple('Apple'),
  crown('Crown'),
  mug('Mug'),
  umbrella('Umbrella'),
  ghost('Ghost'),
  turtle('Turtle'),
  bird('Bird'),
  castle('Castle'),
  boat('Boat'),
  bulb('Bulb'),
  hourglass('Hourglass'),
  bone('Bone'),

  /// A capital letter; the variant selects A–Z.
  letter('Letter');

  const ShapeType(this.label);
  final String label;
}

/// A silhouette request: which shape, which variation of it, and the size of
/// the sampling grid. The concrete occupancy mask is produced by `ShapeUtils`.
class ShapeModel {
  const ShapeModel(this.type, {this.variant = 0, required this.rows, required this.cols});

  final ShapeType type;
  final int variant;
  final int rows;
  final int cols;
}
