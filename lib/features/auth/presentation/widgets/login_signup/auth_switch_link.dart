import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AuthSwitchLink extends StatelessWidget {
  final String prefixText;
  final String actionText;
  final String targetRoute;

  const AuthSwitchLink({
    super.key,
    required this.prefixText,
    required this.actionText,
    required this.targetRoute,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GestureDetector(
        onTap: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(targetRoute);
          }
        },
        child: RichText(
          text: TextSpan(
            text: prefixText,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 14,
            ),
            children: [
              TextSpan(
                text: actionText,
                style: const TextStyle(
                  color: Color(0xFF2563EB),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
