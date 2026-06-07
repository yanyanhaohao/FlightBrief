import 'app_local_store.dart';

class AgentRecentQuestionsStore {
  AgentRecentQuestionsStore._();
  static final AgentRecentQuestionsStore instance = AgentRecentQuestionsStore._();

  static const maxCount = 10;

  Future<List<String>> load() => AppLocalStore.instance.loadAgentRecentQuestions();

  Future<List<String>> add(String question) async {
    final q = question.trim();
    if (q.isEmpty) return load();

    final list = await load();
    list.removeWhere((e) => e == q);
    list.insert(0, q);
    if (list.length > maxCount) {
      list.removeRange(maxCount, list.length);
    }
    await AppLocalStore.instance.saveAgentRecentQuestions(list);
    return list;
  }
}
