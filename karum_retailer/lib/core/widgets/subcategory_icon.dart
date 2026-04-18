import 'package:flutter/material.dart';

class SubCategoryIcon extends StatelessWidget {
  final String title;
  final String imageUrl;

  const SubCategoryIcon({super.key, required this.title, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 80,
          height: 80,
          child: Image.network(imageUrl, fit: BoxFit.cover, errorBuilder: (c,e,s) => const CircleAvatar(backgroundColor: Color(0xFFF4F6F8))),
        ),
        const SizedBox(height: 4),
        Text(title, style: const TextStyle(fontSize: 14)),
      ],
    );
  }
}
