import 'package:material_ui/material_ui.dart';
import 'package:vector_math/vector_math.dart' as vm;

/// The colour as a `Vector4` of channels in 0.0–1.0, the form materials
/// take.
///
/// `Color.r`, `.g`, `.b` and `.a` are already scaled by the `Color`
/// constructor, so they must not be divided by 255 a second time; that is
/// what the 8-bit `Color.red` and friends are for.
vm.Vector4 rgbToVector4(Color color) {
  return vm.Vector4(color.r, color.g, color.b, color.a);
}
