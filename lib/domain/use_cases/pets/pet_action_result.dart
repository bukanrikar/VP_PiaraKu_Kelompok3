/// Result returned by Module A pet/time use cases.
class PetActionResult {
  const PetActionResult._({
    required this.isSuccess,
    this.message,
    this.runawayMessages = const [],
  });

  const PetActionResult.success({
    String? message,
    List<String> runawayMessages = const [],
  }) : this._(
          isSuccess: true,
          message: message,
          runawayMessages: runawayMessages,
        );

  const PetActionResult.rejected(String message)
      : this._(
          isSuccess: false,
          message: message,
        );

  final bool isSuccess;
  final String? message;
  final List<String> runawayMessages;
}
