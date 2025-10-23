import 'dart:io';
import 'dart:math';

/// ------------------------------------------------------------
/// CLI de Rutas con:
///  - Matriz extendida (múltiples líneas por par).
///  - Enumeración de TODAS las rutas simples (peor → mejor).
///  - Ruta recomendada con Modified Dijkstra (transfer/walking penalty).
/// Basado en: "Public transport route planning: Modified Dijkstra's algorithm"
/// (Bozyiğit et al., 2017) — función de penalidad y matrices W y L. 
/// ------------------------------------------------------------

class Edge {
  final String to;
  final int weight;   // costo del tramo
  final String line;  // L1..L6 (o "WALK" si hubiese caminata)
  const Edge(this.to, this.weight, this.line);
}

class PathResult {
  final List<String> nodes;
  final List<Edge> edges;
  final int baseCost;
  final int transfers;

  PathResult(this.nodes, this.edges, this.baseCost)
      : transfers = _calculateTransfers(edges);

  static int _calculateTransfers(List<Edge> edges) {
    int count = 0;
    for (int i = 1; i < edges.length; i++) {
      if (edges[i].line != edges[i - 1].line) {
        count++;
      }
    }
    return count;
  }
}

/// Grafo dirigido con multiaristas (tu matriz extendida)
final Map<String, List<Edge>> graph = {
  'A': [
    Edge('B', 5, 'L1'),
    Edge('D', 5, 'L2'),
    Edge('D', 5, 'L6'),
    Edge('E', 5, 'L3'),
    Edge('E', 5, 'L4'),
  ],
  'B': [
    Edge('A', 5, 'L1'), // A<->B (no dirigida en tu diseño)
    Edge('C', 6, 'L1'),
  ],
  'C': [
    Edge('B', 6, 'L1'), // B<->C
    Edge('F', 5, 'L1'),
  ],
  'D': [
    Edge('F', 6, 'L2'),
    Edge('F', 6, 'L5'),
  ],
  'E': [
    Edge('F', 8, 'L3'),
    Edge('G', 4, 'L4'),
  ],
  'F': [
    Edge('C', 5, 'L1'), // C<->F
    Edge('H', 6, 'L2'), // F<->H
    Edge('I', 3, 'L5'), // F<->I
    Edge('I', 3, 'L4'), // F<->I
  ],
  'G': [
    Edge('H', 2, 'L4'),
  ],
  'H': [
    Edge('F', 6, 'L2'), // idem F<->H
    Edge('J', 3, 'L4'),
  ],
  'I': [
    Edge('F', 3, 'L5'), // idem F<->I
    Edge('F', 3, 'L4'), // idem F<->I
  ],
  'J': [],
};

Set<String> allStops() {
  final s = <String>{}..addAll(graph.keys);
  for (final outs in graph.values) {
    for (final e in outs) s.add(e.to);
  }
  return s;
}

/// ---------- Matriz extendida (L:W;...) ----------
Map<(int,int), List<Edge>> adjacencyExtended(List<String> nodes) {
  final idx = {for (int i = 0; i < nodes.length; i++) nodes[i]: i};
  final map = <(int,int), List<Edge>>{};
  for (final u in graph.keys) {
    for (final e in graph[u]!) {
      final i = idx[u]!, j = idx[e.to]!;
      map.putIfAbsent((i,j), () => []).add(e);
    }
  }
  return map;
}

void printMatrixExtended() {
  final nodes = allStops().toList()..sort();
  final ext = adjacencyExtended(nodes);
  const w = 14; // ancho por celda

  stdout.write(' '.padLeft(3));
  for (final n in nodes) {
    stdout.write(n.padLeft(w));
  }
  stdout.writeln();

  for (int i = 0; i < nodes.length; i++) {
    stdout.write(nodes[i].padLeft(3));
    for (int j = 0; j < nodes.length; j++) {
      final list = ext[(i,j)] ?? const [];
      if (list.isEmpty) {
        stdout.write(' ${'—'.padLeft(w-1)}');
      } else {
        final cell = list.map((e) => '${e.line}:${e.weight}').join(';');
        final shown = cell.length <= w ? cell : cell.substring(0, w-1) + '…';
        stdout.write(' ${shown.padLeft(w-1)}');
      }
    }
    stdout.writeln();
  }
}

/// ---------- DFS: todas las rutas simples (para listar opciones) ----------
List<PathResult> findAllPaths(String start, String goal) {
  final results = <PathResult>[];
  final visited = <String>{};

  void dfs(String u, List<String> nodes, List<Edge> edges) {
    if (u == goal) {
      final base = edges.fold<int>(0, (s, e) => s + e.weight);
      results.add(PathResult(List.unmodifiable(nodes), List.unmodifiable(edges), base));
      return;
    }
    visited.add(u);
    for (final e in graph[u] ?? const []) {
      if (!visited.contains(e.to)) {
        dfs(e.to, [...nodes, e.to], [...edges, e]);
      }
    }
    visited.remove(u);
  }

  dfs(start, [start], []);
  // Peor → Mejor por costo base
  results.sort((a, b) => b.baseCost.compareTo(a.baseCost));
  return results;
}

/// ---------- Modified Dijkstra (con penalidades) ----------
/// Construye W[u][v] como el peso mínimo entre u→v,
/// y L[u][v] como el conjunto de líneas disponibles entre u→v.
class _Adj {
  final Map<String, Map<String, int>> W = {};
  final Map<String, Map<String, Set<String>>> L = {};
}

_Adj buildWL() {
  final adj = _Adj();
  for (final u in graph.keys) {
    adj.W[u] = {};
    adj.L[u] = {};
  }
  for (final u in graph.keys) {
    for (final e in graph[u]!) {
      final w = adj.W[u]![e.to];
      if (w == null || e.weight < w) adj.W[u]![e.to] = e.weight;
      adj.L[u]!.putIfAbsent(e.to, () => <String>{}).add(e.line);
    }
  }
  return adj;
}

/// PenaltyFunction (paper): devuelve (penalty, intersectedLines)
(int, Set<String>?) penaltyFunction(Set<String>? currentLines,
                                    Set<String>? adjacentLines,
                                    int transferPenalty,
                                    int walkingPenalty) {
  // En este modelo, "walking" sería adjacentLines == null.
  int penalty = 0;

  if (currentLines == null) {                 // se llegó caminando (o inicio)
    if (adjacentLines == null) {              // caminando -> caminando
      penalty = walkingPenalty;
      return (penalty, null);
    } else {                                  // caminando -> línea
      penalty = transferPenalty;
      return (penalty, Set<String>.from(adjacentLines));
    }
  } else {                                    // se llegó por alguna(s) línea(s)
    if (adjacentLines == null) {              // línea -> caminando
      // El paper no penaliza explícitamente este caso; dejamos 0.
      return (0, null);
    } else {                                  // línea -> (posibles) líneas
      final inter = currentLines.intersection(adjacentLines);
      if (inter.isEmpty) {
        penalty = transferPenalty;            // cambio de línea
        return (penalty, Set<String>.from(adjacentLines));
      } else {
        // se puede continuar sin cambio de línea (preferir intersección)
        return (0, inter);
      }
    }
  }
}

/// Modified Dijkstra: devuelve (ruta, costo_total, costo_base, transfers)
({List<String> nodes, List<Edge> edges, int total, int base, int transfers})
modifiedDijkstra(String source, String target,
                 {int transferPenalty = 0, int walkingPenalty = 0}) {
  final nodes = allStops().toList()..sort();
  final adj = buildWL();

  // Inicialización
  final cost = {for (final v in nodes) v: 1<<30};
  final prev = <String,String?>{for (final v in nodes) v: null};
  final prevEdge = <String,Edge?>{for (final v in nodes) v: null};
  final linesAt = <String, Set<String>?>{for (final v in nodes) v: null}; // líneas con las que se llega a v

  cost[source] = 0;

  final unvis = <String>{...nodes};
  while (unvis.isNotEmpty) {
    // extrae mínimo
    String? curr;
    int best = 1<<30;
    for (final v in unvis) {
      final c = cost[v]!;
      if (c < best) { best = c; curr = v; }
    }
    if (curr == null) break;
    unvis.remove(curr);
    if (curr == target) break;

    final neighW = adj.W[curr]!;
    final neighL = adj.L[curr]!; // puede no tener clave para todos los vecinos

    for (final v in neighW.keys) {
      final w = neighW[v]!;                         // peso mínimo curr->v
      final setLines = neighL[v];                   // set de líneas curr->v
      final (pen, interLines) = penaltyFunction(linesAt[curr], setLines,
                                                transferPenalty, walkingPenalty);
      final alt = cost[curr]! + w + pen;
      if (alt < cost[v]!) {
        cost[v] = alt;
        prev[v] = curr;
        // Para reconstruir el Edge real, elegimos una línea válida:
        final chosenLine = (interLines != null && interLines.isNotEmpty)
            ? interLines.first
            : (setLines != null && setLines.isNotEmpty ? setLines.first : 'WALK');
        prevEdge[v] = Edge(v, w, chosenLine);
        linesAt[v] = interLines; // según el paper
      }
    }
  }




if (cost[target] == (1<<30)) {
  return (nodes: const [], edges: const [], total: 1<<30, base: 0, transfers: 0);
}

List<String> rnodes = <String>[];
List<Edge> redges = <Edge>[];

String? cur = target;
while (cur != null) {
  rnodes.add(cur);
  final e = prevEdge[cur];
  if (e != null) redges.add(e);
  cur = prev[cur];
}

// Invertir el orden (usar getter `reversed` + `toList()`)
rnodes = rnodes.reversed.toList();
redges = redges.reversed.toList();


  // costo base y transbordos reales del camino elegido
  int base = 0, transfers = 0;
  for (int i = 0; i < redges.length; i++) {
    base += redges[i].weight;
    if (i > 0 && redges[i].line != redges[i-1].line) transfers++;
  }
  final total = base + transfers * transferPenalty; // walkingPenalty pudo aplicarse en alt si hubiera "WALK"
  return (nodes: rnodes, edges: redges, total: total, base: base, transfers: transfers);
}

/// ---------- MAIN ----------
void main() {
  // 1) Matriz extendida
  stdout.writeln('MATRIZ EXTENDIDA (dirigida; celdas con L:W;… )');
  printMatrixExtended();
  stdout.writeln('');

  // 2) Entrada usuario
  final nodes = allStops().toList()..sort();
  stdout.writeln('Nodos disponibles: ${nodes.join(', ')}');
  stdout.write('Nodo de entrada (origen): ');
  final s = stdin.readLineSync()?.trim().toUpperCase();
  stdout.write('Nodo de salida (destino): ');
  final t = stdin.readLineSync()?.trim().toUpperCase();
  if (s == null || t == null || !nodes.contains(s) || !nodes.contains(t)) {
    stdout.writeln('Entrada inválida. Debes elegir entre: ${nodes.join(', ')}');
    return;
  }

  // 3) Penalidades para Modified Dijkstra (por defecto 0)
  stdout.write('Penalidad por TRANSBORDO (entero, ej. 0,5,10): ');
  final tp = int.tryParse(stdin.readLineSync()?.trim() ?? '0') ?? 0;
  stdout.write('Penalidad por CAMINAR (entero, ej. 0,5,10): ');
  final wp = int.tryParse(stdin.readLineSync()?.trim() ?? '0') ?? 0;

  // 4) Enumeración de rutas (peor → mejor) por costo base
  final results = findAllPaths(s, t);
  if (results.isEmpty) {
    stdout.writeln('No hay rutas $s → $t');
  } else {
    stdout.writeln('\nRUTAS de $s → $t (peor → mejor por costo base):\n');
    for (int i = 0; i < results.length; i++) {
      final r = results[i];
      final legs = <String>[];
      for (int k = 0; k < r.edges.length; k++) {
        final e = r.edges[k];
        legs.add('${r.nodes[k]} -(${e.line}:${e.weight})-> ${r.nodes[k + 1]}');
      }
      stdout.writeln(
        '${(i+1).toString().padLeft(2)}) '
        '${r.nodes.join(' → ')}   (costo_base=${r.baseCost}, transbordos=${r.transfers})'
      );
      stdout.writeln('    ' + legs.join('  |  '));
    }
  }

  // 5) Recomendación con Modified Dijkstra (penalidades)
  final md = modifiedDijkstra(s, t, transferPenalty: tp, walkingPenalty: wp);
  if (md.nodes.isEmpty) {
    stdout.writeln('\nNo hay ruta alcanzable para Modified Dijkstra.');
  } else {
    final legs = [
      for (int i = 0; i < md.edges.length; i++)
        '${md.nodes[i]} -(${md.edges[i].line}:${md.edges[i].weight})-> ${md.nodes[i+1]}'
    ].join('  |  ');
    stdout.writeln('Ruta: ${md.nodes.join(' → ')}');
    stdout.writeln('Tramos: $legs');
    stdout.writeln('Costo base = ${md.base} | Transbordos = ${md.transfers} | Penalidad(T) = $tp | Total = ${md.total}');
  }
}
