import 'app_local_store.dart';

class AgentRecentQuestionsStore {
  AgentRecentQuestionsStore._();
  static final AgentRecentQuestionsStore instance = AgentRecentQuestionsStore._();

  static const maxCount = 5;

  Future<List<String>> load() async {
    final list = await AppLocalStore.instance.loadAgentRecentQuestions();
    if (list.length <= maxCount) return list;
    final trimmed = list.sublist(0, maxCount);
    await AppLocalStore.instance.saveAgentRecentQuestions(trimmed);
    return trimmed;
  }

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
