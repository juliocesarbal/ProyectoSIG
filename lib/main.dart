import 'package:flutter/material.dart';
import 'graph_logic.dart';

void main() {
  runApp(const RutasApp());
}

class RutasApp extends StatelessWidget {
  const RutasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Planificador de Rutas',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        cardTheme: CardThemeData(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      home: const RutasHomePage(),
    );
  }
}

class RutasHomePage extends StatefulWidget {
  const RutasHomePage({super.key});

  @override
  State<RutasHomePage> createState() => _RutasHomePageState();
}

class _RutasHomePageState extends State<RutasHomePage> {
  final List<String> nodes = allStops().toList()..sort();
  String? selectedOrigin;
  String? selectedDestination;
  int transferPenalty = 5;
  int walkingPenalty = 0;

  List<PathResult>? allPaths;
  ({List<String> nodes, List<Edge> edges, int total, int base, int transfers})? recommendedPath;
  bool showMatrix = false;

  void calculateRoutes() {
    if (selectedOrigin == null || selectedDestination == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.warning_amber, color: Colors.white),
              SizedBox(width: 8),
              Text('Por favor selecciona origen y destino'),
            ],
          ),
          backgroundColor: Colors.orange.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    setState(() {
      allPaths = findAllPaths(selectedOrigin!, selectedDestination!);
      recommendedPath = modifiedDijkstra(
        selectedOrigin!,
        selectedDestination!,
        transferPenalty: transferPenalty,
        walkingPenalty: walkingPenalty,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.directions_bus, size: 28),
            SizedBox(width: 12),
            Text('Planificador de Rutas'),
          ],
        ),
        backgroundColor: colorScheme.primaryContainer,
        foregroundColor: colorScheme.onPrimaryContainer,
        elevation: 0,
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header con degradado
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    colorScheme.primaryContainer,
                    colorScheme.surfaceContainerLowest,
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
              child: Column(
                children: [
                  Text(
                    'Sistema de Rutas con Modified Dijkstra',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onPrimaryContainer,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Planificación óptima de transporte público',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onPrimaryContainer.withOpacity(0.8),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),

            // Contenido principal
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Selector de rutas
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.route, color: colorScheme.primary),
                              const SizedBox(width: 8),
                              Text(
                                'Selección de Ruta',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // Origen
                          _buildDropdownField(
                            context,
                            label: 'Origen',
                            icon: Icons.trip_origin,
                            value: selectedOrigin,
                            hint: 'Selecciona el punto de partida',
                            items: nodes,
                            onChanged: (value) {
                              setState(() {
                                selectedOrigin = value;
                                allPaths = null;
                                recommendedPath = null;
                              });
                            },
                          ),
                          const SizedBox(height: 16),

                          // Destino
                          _buildDropdownField(
                            context,
                            label: 'Destino',
                            icon: Icons.location_on,
                            value: selectedDestination,
                            hint: 'Selecciona el punto de llegada',
                            items: nodes,
                            onChanged: (value) {
                              setState(() {
                                selectedDestination = value;
                                allPaths = null;
                                recommendedPath = null;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Penalidades
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.tune, color: colorScheme.primary),
                              const SizedBox(width: 8),
                              Text(
                                'Parámetros de Optimización',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // Transfer Penalty
                          _buildSliderField(
                            context,
                            label: 'Penalidad por Transbordo',
                            icon: Icons.swap_horiz,
                            value: transferPenalty,
                            color: Colors.orange,
                            onChanged: (value) {
                              setState(() {
                                transferPenalty = value.toInt();
                                recommendedPath = null;
                              });
                            },
                          ),
                          const SizedBox(height: 20),

                          // Walking Penalty
                          _buildSliderField(
                            context,
                            label: 'Penalidad por Caminar',
                            icon: Icons.directions_walk,
                            value: walkingPenalty,
                            color: Colors.green,
                            onChanged: (value) {
                              setState(() {
                                walkingPenalty = value.toInt();
                                recommendedPath = null;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Botones de acción
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          onPressed: calculateRoutes,
                          icon: const Icon(Icons.search),
                          label: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Text('Calcular Rutas', style: TextStyle(fontSize: 16)),
                          ),
                          style: FilledButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            setState(() {
                              showMatrix = !showMatrix;
                            });
                          },
                          icon: Icon(showMatrix ? Icons.visibility_off : Icons.grid_on),
                          label: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Text(showMatrix ? 'Ocultar' : 'Matriz'),
                          ),
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Visualización del grafo y matriz
                  if (showMatrix)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.account_tree, color: colorScheme.primary),
                                const SizedBox(width: 8),
                                Text(
                                  'Grafo de Transporte',
                                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.asset(
                                'assets/imagenGrafos.png',
                                fit: BoxFit.contain,
                              ),
                            ),
                            const SizedBox(height: 20),
                            ExpansionTile(
                              leading: Icon(Icons.table_chart, color: colorScheme.primary),
                              title: const Text(
                                'Matriz de Adyacencia Extendida',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade100,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Text(
                                      getMatrixExtendedString(),
                                      style: const TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Ruta Recomendada
                  if (recommendedPath != null && recommendedPath!.nodes.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Card(
                      color: colorScheme.primaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.stars, color: colorScheme.onPrimaryContainer),
                                const SizedBox(width: 8),
                                Text(
                                  'Ruta Recomendada',
                                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.onPrimaryContainer,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Optimizada con Modified Dijkstra',
                              style: TextStyle(
                                fontSize: 12,
                                fontStyle: FontStyle.italic,
                                color: colorScheme.onPrimaryContainer.withOpacity(0.8),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    recommendedPath!.nodes.join(' → '),
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    children: [
                                      _buildInfoChip(
                                        icon: Icons.schedule,
                                        label: 'Base',
                                        value: '${recommendedPath!.base}',
                                        color: Colors.blue,
                                      ),
                                      const SizedBox(width: 8),
                                      _buildInfoChip(
                                        icon: Icons.swap_horiz,
                                        label: 'Transbordos',
                                        value: '${recommendedPath!.transfers}',
                                        color: Colors.orange,
                                      ),
                                      const SizedBox(width: 8),
                                      _buildInfoChip(
                                        icon: Icons.calculate,
                                        label: 'Total',
                                        value: '${recommendedPath!.total}',
                                        color: Colors.green,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  const Divider(),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Detalles del Recorrido',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  ...List.generate(recommendedPath!.edges.length, (i) {
                                    final edge = recommendedPath!.edges[i];
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: _getLineColor(edge.line),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              edge.line,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            '${recommendedPath!.nodes[i]} → ${recommendedPath!.nodes[i + 1]}',
                                            style: const TextStyle(fontSize: 14),
                                          ),
                                          const Spacer(),
                                          Text(
                                            'Costo: ${edge.weight}',
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  // Todas las rutas
                  if (allPaths != null && allPaths!.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.list_alt, color: colorScheme.primary),
                                const SizedBox(width: 8),
                                Text(
                                  'Todas las Rutas (${allPaths!.length})',
                                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Ordenadas de peor a mejor por costo base',
                              style: TextStyle(
                                fontSize: 12,
                                fontStyle: FontStyle.italic,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 16),
                            ...allPaths!.asMap().entries.map((entry) {
                              final index = entry.key;
                              final path = entry.value;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    border: Border.all(color: Colors.grey.shade300),
                                    borderRadius: BorderRadius.circular(12),
                                    color: index == allPaths!.length - 1
                                        ? Colors.green.shade50
                                        : Colors.white,
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: index == allPaths!.length - 1
                                                  ? Colors.green
                                                  : Colors.grey.shade400,
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              '${index + 1}',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Text(
                                              path.nodes.join(' → '),
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.orange.shade100,
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.swap_horiz,
                                                  size: 14,
                                                  color: Colors.orange.shade900,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  '${path.transfers}',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.orange.shade900,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.blue.shade100,
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              'Costo: ${path.baseCost}',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: Colors.blue.shade900,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 4,
                                        children: List.generate(path.edges.length, (k) {
                                          final e = path.edges[k];
                                          return Chip(
                                            avatar: CircleAvatar(
                                              backgroundColor: _getLineColor(e.line),
                                              child: const Text(
                                                '',
                                                style: TextStyle(fontSize: 0),
                                              ),
                                            ),
                                            label: Text(
                                              '${path.nodes[k]} → ${path.nodes[k + 1]} (${e.line}:${e.weight})',
                                              style: const TextStyle(fontSize: 11),
                                            ),
                                            padding: EdgeInsets.zero,
                                            visualDensity: VisualDensity.compact,
                                          );
                                        }),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdownField(
    BuildContext context, {
    required String label,
    required IconData icon,
    required String? value,
    required String hint,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(8),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: value,
              hint: Text(hint),
              items: items.map((String node) {
                return DropdownMenuItem<String>(
                  value: node,
                  child: Text(node),
                );
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSliderField(
    BuildContext context, {
    required String label,
    required IconData icon,
    required int value,
    required Color color,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                value.toString(),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _getDarkerShade(color),
                ),
              ),
            ),
          ],
        ),
        Slider(
          value: value.toDouble(),
          min: 0,
          max: 20,
          divisions: 20,
          label: value.toString(),
          activeColor: color,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  color: _getLighterShade(color),
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _getDarkerShade(color),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _getLineColor(String line) {
    // Colores basados en ImagenGrafos.png
    switch (line) {
      case 'L1':
        return const Color(0xFFE53935); // Rojo
      case 'L2':
        return const Color(0xFF00BCD4); // Cyan/Celeste
      case 'L3':
        return const Color(0xFF66BB6A); // Verde
      case 'L4':
        return const Color(0xFF212121); // Negro
      case 'L5':
        return const Color(0xFF9C27B0); // Púrpura/Morado
      case 'L6':
        return const Color(0xFFFFA726); // Amarillo/Naranja
      default:
        return Colors.grey;
    }
  }

  Color _getDarkerShade(Color color) {
    return Color.fromRGBO(
      (color.red * 0.7).toInt(),
      (color.green * 0.7).toInt(),
      (color.blue * 0.7).toInt(),
      1,
    );
  }

  Color _getLighterShade(Color color) {
    return Color.fromRGBO(
      (color.red * 0.8).toInt(),
      (color.green * 0.8).toInt(),
      (color.blue * 0.8).toInt(),
      1,
    );
  }
}
