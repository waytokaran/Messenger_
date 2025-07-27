import 'package:flutter/material.dart';

class AboutPage extends StatelessWidget {
  final String name;
  final String email;
  final String passwordMasked;

  const AboutPage({
    super.key,
    required this.name,
    required this.email,
    required this.passwordMasked,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: Padding(
        padding: const EdgeInsets.only(left: 1, right: 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 30),
            CircleAvatar(
              radius: 60,
              backgroundColor: Colors.grey.shade200,
              child: const Icon(
                Icons.person_outline,
                size: 60,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              "Profile Info",
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 50),
            InfoRow(label: 'Name', value: name),
            InfoRow(label: 'Email', value: email),
            InfoRow(label: 'Password', value: passwordMasked),
          ],
        ),
      ),
    );
  }
}

class InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const InfoRow({
    super.key,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final labelStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w500,
    );
    final valueStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(
      color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.8),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 90, vertical: 20),
      child: Row(
        children: [
          SizedBox(width: 90, child: Text("$label:", style: labelStyle)),
          Expanded(child: Text(value, style: valueStyle)),
        ],
      ),
    );
  }
}
