import 'dart:io';

import 'package:image/image.dart' as img;

void main() async {
  const int size = 1024;
  final img.Image canvas = img.Image(width: size, height: size);

  // Background with rounded corners (black)
  const int bgColor = 0xFF000000; // opaque black
  const int radius = 180;
  _fillRoundedRect(canvas, 64, 64, size - 64, size - 64, radius, bgColor);

  // Inner rounded rectangle to create subtle inset (dark gray shadow)
  const int insetColor = 0xFF111111;
  _strokeRoundedRect(canvas, 64, 64, size - 64, size - 64, radius, insetColor, 8);

  // Two horizontal white bars centered
  const int barColor = 0xFFFFFFFF;
  final int barWidth = (size * 0.56).toInt();
  final int barHeight = (size * 0.06).toInt();
  final int gap = (size * 0.10).toInt();

  final int centerX = size ~/ 2;
  final int centerY = size ~/ 2;

  // Top bar
  _fillRoundedRect(
    canvas,
    centerX - barWidth ~/ 2,
    centerY - gap - barHeight,
    centerX + barWidth ~/ 2,
    centerY - gap,
    barHeight ~/ 2,
    barColor,
  );
  // Bottom bar
  _fillRoundedRect(
    canvas,
    centerX - barWidth ~/ 2,
    centerY + gap,
    centerX + barWidth ~/ 2,
    centerY + gap + barHeight,
    barHeight ~/ 2,
    barColor,
  );

  // Ensure directory exists
  final File outFile = File('assets/images/app_icon.png');
  await outFile.parent.create(recursive: true);

  final List<int> png = img.encodePng(canvas);
  await outFile.writeAsBytes(png);
  stdout.writeln('Generated: ${outFile.path}');
}

void _fillRoundedRect(img.Image dst, int left, int top, int right, int bottom, int radius, int color) {
  // Clamp
  left = left.clamp(0, dst.width - 1);
  right = right.clamp(0, dst.width - 1);
  top = top.clamp(0, dst.height - 1);
  bottom = bottom.clamp(0, dst.height - 1);

  final int width = right - left;
  final int height = bottom - top;
  final img.Image rect = img.Image(width: width, height: height);
  img.fill(rect, 0x00000000);

  // Draw a rounded rectangle mask then composite color
  final img.Image mask = img.Image(width: width, height: height);
  img.fill(mask, 0x00000000);
  img.drawRoundedRect(mask, 0, 0, width - 1, height - 1, radius: radius, color: 0xFFFFFFFF, filled: true);

  final img.Image colored = img.Image(width: width, height: height);
  img.fill(colored, color);
  final img.Image clipped = img.copyResize(colored, width: width, height: height);
  img.compositeImage(rect, clipped, mask: mask);

  img.copyInto(dst, rect, dstX: left, dstY: top, blend: false);
}

void _strokeRoundedRect(img.Image dst, int left, int top, int right, int bottom, int radius, int color, int thickness) {
  // Outer
  img.drawRoundedRect(dst, left, top, right, bottom, radius: radius, color: color, thickness: thickness, filled: false);
}


