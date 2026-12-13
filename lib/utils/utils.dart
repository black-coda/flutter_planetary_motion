import 'package:vector_math/vector_math.dart' as vm;

vm.Vector4 rgbToVector4(int r, int g, int b, [double alpha = 1.0]) {
  return vm.Vector4(r / 255.0, g / 255.0, b / 255.0, alpha);
}

