import 'package:equatable/equatable.dart';

class Menu extends Equatable {
  const Menu({
    required this.id,
    required this.code,
    required this.name,
    this.isVisible = true,
    this.isNew = false,
  });

  final int id;
  final String code;
  final String name;
  final bool isVisible;

  /// Shows a red "Baru" badge on the Home tile.
  final bool isNew;

  @override
  List<Object?> get props => [
        id,
        code,
        name,
        isVisible,
        isNew,
      ];
}
