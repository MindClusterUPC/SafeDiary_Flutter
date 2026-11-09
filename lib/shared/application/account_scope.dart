/// Session generation shared by contexts, without exposing credentials.
class AccountScope {
  int? accountId;
  int revision = 0;
  bool get authenticated => accountId != null;
  void bind(int? value) {
    accountId = value;
    revision++;
  }
}
