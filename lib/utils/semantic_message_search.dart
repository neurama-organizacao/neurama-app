// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:math' as math;

import 'package:matrix/matrix.dart';

class SemanticSearchHit {
  final Room room;
  final Event event;
  final String body;
  final String snippet;
  final double score;
  final bool isSemanticMatch;
  final Set<String> matchedTokens;

  const SemanticSearchHit({
    required this.room,
    required this.event,
    required this.body,
    required this.snippet,
    required this.score,
    required this.isSemanticMatch,
    required this.matchedTokens,
  });
}

class SemanticTextMatch {
  final double score;
  final bool isSemanticOnly;
  final Set<String> matchedTokens;

  const SemanticTextMatch({
    required this.score,
    required this.isSemanticOnly,
    required this.matchedTokens,
  });
}

/// Motor local de busca inteligente/semântica em PT-BR sobre mensagens
/// descriptografadas no cache local (funciona 100% com E2EE sem enviar
/// conteúdo para servidores externos).
abstract final class SemanticMessageSearch {
  static const Map<String, String> _diacriticsMap = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ã': 'a',
    'ä': 'a',
    'å': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'í': 'i',
    'ì': 'i',
    'î': 'i',
    'ï': 'i',
    'ó': 'o',
    'ò': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ú': 'u',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
    'ñ': 'n',
    'ý': 'y',
    'ÿ': 'y',
  };

  static const Set<String> _stopWords = {
    'a',
    'o',
    'e',
    'de',
    'da',
    'do',
    'das',
    'dos',
    'em',
    'no',
    'na',
    'nos',
    'nas',
    'um',
    'uma',
    'uns',
    'umas',
    'por',
    'pra',
    'pro',
    'para',
    'com',
    'sem',
    'que',
    'se',
    'ao',
    'aos',
    'ou',
    'the',
    'and',
    'for',
    'with',
  };

  /// Grupos de termos semanticamente relacionados no dia a dia de equipes
  /// (financeiro, jurídico, CRM, infra, produto, reuniões, etc.).
  static const List<Set<String>> _synonymClusters = [
    {
      'financeiro',
      'financas',
      'dinheiro',
      'pagamento',
      'pagar',
      'pago',
      'pix',
      'boleto',
      'fatura',
      'faturamento',
      'cobranca',
      'cobrar',
      'nota',
      'nf',
      'nfe',
      'nfse',
      'recibo',
      'comprovante',
      'saldo',
      'extrato',
      'lucro',
      'lucros',
      'receita',
      'despesa',
      'imposto',
      'fiscal',
      'contabil',
      'contabilidade',
      'c6',
      'banco',
      'juros',
      'recebiveis',
      'checkout',
      'pay',
    },
    {
      'juridico',
      'contrato',
      'contratos',
      'contratual',
      'clausula',
      'ata',
      'atas',
      'assinatura',
      'assinar',
      'aditivo',
      'alteracao',
      'distrato',
      'processo',
      'advogado',
      'societario',
      'cnpj',
      'compliance',
      'termo',
      'termos',
    },
    {
      'reuniao',
      'reunioes',
      'call',
      'video',
      'chamada',
      'ligacao',
      'agenda',
      'agendar',
      'horario',
      'calendario',
      'meet',
      'zoom',
      'alinhamento',
      'compromisso',
    },
    {
      'cliente',
      'clientes',
      'lead',
      'leads',
      'crm',
      'venda',
      'vendas',
      'comercial',
      'proposta',
      'orcamento',
      'pipeline',
      'pipelines',
      'funil',
      'atendimento',
      'suporte',
      'onboarding',
      'whatsapp',
      'whats',
    },
    {
      'acesso',
      'senha',
      'senhas',
      'login',
      'entrar',
      'token',
      'chave',
      'chaves',
      'credencial',
      'credenciais',
      'permissao',
      'permissoes',
      'verificacao',
      'verificar',
      'cadastro',
      'aprovacao',
      'aprovar',
      'autenticacao',
      'email',
    },
    {
      'audio',
      'voz',
      'microfone',
      'mic',
      'gravacao',
      'gravar',
      'som',
      'ouvir',
      'ogg',
      'aac',
      'm4a',
    },
    {
      'erro',
      'erros',
      'bug',
      'bugs',
      'falha',
      'problema',
      'problemas',
      'travou',
      'quebrou',
      'corrigir',
      'correcao',
      'ajuste',
      'ajustes',
      'fix',
      'atualizacao',
      'att',
      'versao',
      'deploy',
      'build',
      'release',
    },
    {
      'arquivo',
      'arquivos',
      'documento',
      'documentos',
      'doc',
      'pdf',
      'planilha',
      'excel',
      'csv',
      'drive',
      'anexo',
      'relatorio',
      'relatorios',
      'print',
      'prints',
      'foto',
      'imagem',
      'imagens',
      'tabela',
      'tabelas',
    },
    {
      'servidor',
      'servidores',
      'vm',
      'vps',
      'supabase',
      'neubase',
      'banco',
      'vpn',
      'ssh',
      'infra',
      'dominio',
      'webhook',
      'n8n',
      'api',
      'github',
    },
    {
      'app',
      'aplicativo',
      'apple',
      'ios',
      'iphone',
      'ipad',
      'mac',
      'macos',
      'android',
      'play',
      'testflight',
      'loja',
      'element',
      'hub',
    },
    {
      'projeto',
      'projetos',
      'tarefa',
      'tarefas',
      'demanda',
      'entrega',
      'prazo',
      'cronograma',
      'pendencia',
      'pendencias',
      'prioridade',
      'status',
      'skill',
      'skills',
    },
  ];

  static final Map<String, Set<String>> _synonymLookup = _buildSynonymLookup();

  static Map<String, Set<String>> _buildSynonymLookup() {
    final map = <String, Set<String>>{};
    for (final cluster in _synonymClusters) {
      for (final word in cluster) {
        map.putIfAbsent(word, () => <String>{}).addAll(cluster);
      }
    }
    return map;
  }

  static String normalize(String input) {
    final lower = input.toLowerCase();
    final buffer = StringBuffer();
    for (var i = 0; i < lower.length; i++) {
      final ch = lower[i];
      buffer.write(_diacriticsMap[ch] ?? ch);
    }
    return buffer.toString();
  }

  static List<String> tokenize(String normalized) {
    return normalized
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.isNotEmpty)
        .toList();
  }

  static List<String> _queryTokens(String query) {
    final all = tokenize(normalize(query));
    if (all.length <= 1) return all;
    final filtered = all
        .where((t) => t.length >= 2 && !_stopWords.contains(t))
        .toList();
    return filtered.isEmpty ? all : filtered;
  }

  static Set<String> _expandSynonyms(String token) {
    final expanded = <String>{};
    final exact = _synonymLookup[token];
    if (exact != null) {
      expanded.addAll(exact);
    } else if (token.length >= 4) {
      // Também expande se o token for prefixo ou radical de uma palavra do mapa
      for (final entry in _synonymLookup.entries) {
        if (entry.key.startsWith(token) || token.startsWith(entry.key)) {
          expanded.addAll(entry.value);
          break;
        }
      }
    }
    expanded.remove(token);
    return expanded;
  }

  static int _editDistanceBounded(String a, String b, int maxDistance) {
    final lenA = a.length;
    final lenB = b.length;
    if ((lenA - lenB).abs() > maxDistance) return maxDistance + 1;
    var prev = List<int>.generate(lenB + 1, (j) => j);
    var curr = List<int>.filled(lenB + 1, 0);
    for (var i = 1; i <= lenA; i++) {
      curr[0] = i;
      var rowMin = curr[0];
      final charA = a.codeUnitAt(i - 1);
      for (var j = 1; j <= lenB; j++) {
        final cost = charA == b.codeUnitAt(j - 1) ? 0 : 1;
        final val = math.min(
          math.min(curr[j - 1] + 1, prev[j] + 1),
          prev[j - 1] + cost,
        );
        curr[j] = val;
        if (val < rowMin) rowMin = val;
      }
      if (rowMin > maxDistance) return maxDistance + 1;
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[lenB];
  }

  /// Avalia se [text] combina com [query] (exato, prefixo, fuzzy ou semântico).
  static SemanticTextMatch? matchText(String query, String text) {
    final normalizedQuery = normalize(query).trim();
    if (normalizedQuery.length < 2) return null;

    final normalizedText = normalize(text);
    if (normalizedText.isEmpty) return null;

    final qTokens = _queryTokens(normalizedQuery);
    if (qTokens.isEmpty) return null;

    final tTokens = tokenize(normalizedText);
    if (tTokens.isEmpty) return null;
    final tTokenSet = tTokens.toSet();

    var totalScore = 0.0;
    var directHits = 0;
    var semanticHits = 0;
    final matchedTokens = <String>{};

    // Bônus alto para a frase exata normalizada (sem acento/caixa)
    if (normalizedText.contains(normalizedQuery)) {
      totalScore += 90.0;
    }

    for (final q in qTokens) {
      if (tTokenSet.contains(q)) {
        totalScore += 42.0;
        directHits++;
        matchedTokens.add(q);
        continue;
      }

      // Prefixo / radical (ex.: "fatur" -> "faturamento", "contab" -> "contabil")
      String? prefixHit;
      if (q.length >= 3) {
        for (final t in tTokenSet) {
          if (t.startsWith(q) || (t.length >= 4 && q.startsWith(t))) {
            prefixHit = t;
            break;
          }
        }
      }
      if (prefixHit != null) {
        totalScore += 30.0;
        directHits++;
        matchedTokens.add(prefixHit);
        continue;
      }

      // Substring direta dentro de palavras compostas / URLs / nomes de arquivo
      if (q.length >= 3 && normalizedText.contains(q)) {
        totalScore += 24.0;
        directHits++;
        matchedTokens.add(q);
        continue;
      }

      // Fuzzy (erros de digitação: 1 letra em 4..6 chars, até 2 em 7+ chars)
      String? fuzzyHit;
      if (q.length >= 4) {
        final maxDist = q.length >= 7 ? 2 : 1;
        for (final t in tTokenSet) {
          if (t.length < 3) continue;
          if (_editDistanceBounded(q, t, maxDist) <= maxDist) {
            fuzzyHit = t;
            break;
          }
        }
      }
      if (fuzzyHit != null) {
        totalScore += 20.0;
        directHits++;
        matchedTokens.add(fuzzyHit);
        continue;
      }

      // Expansão semântica (sinônimos / termos do mesmo domínio)
      final synonyms = _expandSynonyms(q);
      String? semanticHit;
      for (final syn in synonyms) {
        if (tTokenSet.contains(syn)) {
          semanticHit = syn;
          break;
        }
        if (syn.length >= 4) {
          for (final t in tTokenSet) {
            if (t.startsWith(syn)) {
              semanticHit = t;
              break;
            }
          }
          if (semanticHit != null) break;
        }
      }
      if (semanticHit != null) {
        totalScore += 14.0;
        semanticHits++;
        matchedTokens.add(semanticHit);
      }
    }

    final totalMatched = directHits + semanticHits;
    if (totalMatched == 0) return null;

    // Em buscas com 2+ palavras, exige ao menos metade das palavras combinando
    if (qTokens.length >= 2 && totalMatched < (qTokens.length / 2).ceil()) {
      return null;
    }

    // Bônus quando 100% dos termos da busca combinam
    if (totalMatched == qTokens.length) {
      totalScore += 25.0;
    }

    return SemanticTextMatch(
      score: totalScore,
      isSemanticOnly: directHits == 0 && semanticHits > 0,
      matchedTokens: matchedTokens,
    );
  }

  static bool matches(String query, String text) =>
      matchText(query, text) != null;

  /// Gera um trecho compacto centralizado em torno do termo encontrado.
  static String buildSnippet(String body, Set<String> matchedTokens) {
    final cleaned = body.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (cleaned.length <= 130) return cleaned;

    final normalized = normalize(cleaned);
    var matchIndex = -1;
    for (final token in matchedTokens) {
      final idx = normalized.indexOf(token);
      if (idx != -1 && (matchIndex == -1 || idx < matchIndex)) {
        matchIndex = idx;
      }
    }
    if (matchIndex <= 32) {
      return '${cleaned.substring(0, 128).trimRight()}…';
    }
    final start = math.max(0, matchIndex - 36);
    final end = math.min(cleaned.length, start + 128);
    final prefix = start > 0 ? '…' : '';
    final suffix = end < cleaned.length ? '…' : '';
    return '$prefix${cleaned.substring(start, end).trim()}$suffix';
  }

  /// Pesquisa mensagens localmente (inclusive salas criptografadas E2EE)
  /// em todas as conversas ativas do cliente, ranqueadas por relevância + data.
  static Future<List<SemanticSearchHit>> searchAcrossRooms(
    Client client,
    String query, {
    int maxResults = 30,
    int eventsPerRoom = 220,
    bool Function()? isCancelled,
  }) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];

    final rooms =
        client.rooms
            .where((r) => !r.isSpace && r.membership == Membership.join)
            .toList()
          ..sort((a, b) {
            final tsA = a.lastEvent?.originServerTs.millisecondsSinceEpoch ?? 0;
            final tsB = b.lastEvent?.originServerTs.millisecondsSinceEpoch ?? 0;
            return tsB.compareTo(tsA);
          });

    final hits = <SemanticSearchHit>[];
    final seenEventIds = <String>{};

    for (final room in rooms) {
      if (isCancelled?.call() == true) return const [];
      List<Event> events;
      try {
        events = await client.database.getEventList(
          room,
          start: 0,
          limit: eventsPerRoom,
        );
      } catch (e, s) {
        Logs().w('Unable to search local messages for room ${room.id}', e, s);
        continue;
      }

      var roomHits = 0;
      for (final event in events) {
        if (isCancelled?.call() == true) return const [];
        if (event.redacted) continue;
        if (event.type != EventTypes.Message &&
            event.type != EventTypes.Encrypted) {
          continue;
        }
        if (event.relationshipType == RelationshipTypes.edit) continue;
        if (!seenEventIds.add(event.eventId)) continue;

        final body = event.body.trim();
        if (body.isEmpty || body == 'Unable to decrypt') continue;

        final match = matchText(trimmed, body);
        if (match == null) continue;

        hits.add(
          SemanticSearchHit(
            room: room,
            event: event,
            body: body,
            snippet: buildSnippet(body, match.matchedTokens),
            score: match.score,
            isSemanticMatch: match.isSemanticOnly,
            matchedTokens: match.matchedTokens,
          ),
        );
        roomHits++;
        if (roomHits >= 5) break;
      }
    }

    hits.sort((a, b) {
      // Agrupa por faixa de relevância (exato/direto acima de semântico)
      final bucketA = a.isSemanticMatch ? 0 : (a.score >= 80 ? 2 : 1);
      final bucketB = b.isSemanticMatch ? 0 : (b.score >= 80 ? 2 : 1);
      if (bucketA != bucketB) return bucketB.compareTo(bucketA);
      if ((a.score - b.score).abs() >= 12) {
        return b.score.compareTo(a.score);
      }
      return b.event.originServerTs.compareTo(a.event.originServerTs);
    });

    if (hits.length > maxResults) {
      return hits.sublist(0, maxResults);
    }
    return hits;
  }
}
