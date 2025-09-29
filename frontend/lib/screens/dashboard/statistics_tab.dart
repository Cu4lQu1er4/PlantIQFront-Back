import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart'; // Librería para gráficos
import 'package:plantiq/generated/l10n.dart'; // Traducciones i18n
import '../../models/cultivo.dart'; // Modelo Cultivo
import '../../models/Riego.dart'; // Modelo LecturaSensor
import '../../services/api_service.dart'; // Servicios API

/// Pantalla que muestra estadísticas de los cultivos,
/// incluyendo gráficos de humedad.
class StatisticsTab extends StatefulWidget {
  const StatisticsTab({super.key});

  @override
  State<StatisticsTab> createState() => _StatisticsTabState();
}

class _StatisticsTabState extends State<StatisticsTab> {
  /// Lista de cultivos obtenida desde la API
  late Future<List<Cultivo1>> futureCultivos;

  /// Lista de lecturas de sensores (humedad)
  Future<List<LecturaSensor>>? futureLecturas;

  /// Estado de la bomba obtenido desde la API
  Future<bool>? futureEstadoBomba;

  /// Cultivo seleccionado en el dropdown
  Cultivo1? selectedCultivo;

  /// Tipo de gráfico: 'line' | 'bar' | 'radialBar'
  String chartType = 'line';

  @override
  void initState() {
    super.initState();
    // Carga inicial de cultivos
    futureCultivos = ApiService.getCultivos1();
    // Carga inicial del estado de la bomba
    futureEstadoBomba = ApiService.getEstadoBomba();
    // No se cargan lecturas todavía hasta seleccionar un cultivo
  }

  /// Función que carga las lecturas de sensores de un cultivo
  void cargarLecturas(int cultivoId) {
    futureLecturas = ApiService.getLecturasSensores(cultivoId: cultivoId);
    setState(() {}); // Actualiza la UI al asignar las lecturas
  }

  /// Función para alternar el estado de la bomba
  void _toggleBomba() async {
    try {
      final currentState = await futureEstadoBomba ?? false;
      bool newState = !currentState;
      await ApiService.activarBomba(newState);

      setState(() {
        futureEstadoBomba = ApiService.getEstadoBomba();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newState
                ? AppLocalizations.of(context).msgBombaEncendida
                : AppLocalizations.of(context).msgBombaApagada,
          ),
        ),
      );

    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme; // Colores del tema actual
    final loc = AppLocalizations.of(context); // Traducciones

    return Scaffold(
      backgroundColor: colors.secondary,
      body: Stack(
        children: [
          FutureBuilder<List<Cultivo1>>(
            future: futureCultivos, // Future que obtiene los cultivos
            builder: (context, cultivoSnapshot) {
              // Mientras se cargan los cultivos
              if (cultivoSnapshot.connectionState == ConnectionState.waiting) {
                return Center(
                  child: CircularProgressIndicator(color: colors.tertiary),
                );
              }
              // Si ocurre un error al cargar los cultivos
              else if (cultivoSnapshot.hasError) {
                return Center(child: Text('Error: ${cultivoSnapshot.error}'));
              }
              // Si no hay cultivos disponibles
              else if (!cultivoSnapshot.hasData ||
                  cultivoSnapshot.data!.isEmpty) {
                return Center(child: Text(loc.noCrops));
              }

              // Cultivos cargados correctamente
              final cultivos = cultivoSnapshot.data!;

              return Column(
                children: [
                  /// Fila con los dropdowns para seleccionar cultivo y tipo de gráfico
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        // Dropdown de cultivos
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: colors.primary,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<Cultivo1>(
                                isExpanded: true,
                                hint: Text(
                                  loc.selectCrop,
                                  style: TextStyle(
                                    color: colors.onPrimary,
                                    fontSize: 16,
                                  ),
                                ),
                                borderRadius: BorderRadius.circular(5),
                                dropdownColor: colors.primary,
                                style: TextStyle(
                                  color: colors.onPrimary,
                                  fontSize: 16,
                                ),
                                value: selectedCultivo,
                                items: cultivos
                                    .map(
                                      (c) => DropdownMenuItem<Cultivo1>(
                                        value: c,
                                        child: Text(c.nombreCultivo),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (c) {
                                  setState(() {
                                    selectedCultivo = c;
                                  });
                                  if (c != null) {
                                    cargarLecturas(
                                      c.id,
                                    ); // Cargar lecturas al seleccionar
                                  }
                                },
                                icon: Icon(
                                  Icons.arrow_drop_down, // Icono de la flecha
                                  color: colors.onPrimary, // Color de la flecha
                                  size: 30, // Tamaño de la flecha
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Dropdown de tipo de gráfico
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: colors.primary,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: chartType,
                                isExpanded: true,
                                borderRadius: BorderRadius.circular(5),
                                dropdownColor: colors.primary,
                                style: TextStyle(
                                  color: colors.onPrimary,
                                  fontSize: 16,
                                ),
                                items: [
                                  DropdownMenuItem(
                                    value: 'line',
                                    child: Text(loc.lines),
                                  ),
                                  DropdownMenuItem(
                                    value: 'bar',
                                    child: Text(loc.bars),
                                  ),
                                  DropdownMenuItem(
                                    value: 'radialBar',
                                    child: Text(loc.radial),
                                  ),
                                ],
                                onChanged: (v) {
                                  setState(() {
                                    chartType =
                                        v ?? 'line'; // Cambiar tipo de gráfico
                                  });
                                },
                                icon: Icon(
                                  Icons.arrow_drop_down, // Icono de la flecha
                                  color: colors.onPrimary, // Color de la flecha
                                  size: 30, // Tamaño de la flecha
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  /// Área principal donde se muestran los gráficos
                  Expanded(
                    child: futureLecturas == null
                        ? Center(
                            child: Text(
                              loc.selectPlotInstruction,
                              style: TextStyle(color: colors.onPrimary),
                            ),
                          )
                        : FutureBuilder<List<LecturaSensor>>(
                            future: futureLecturas,
                            builder: (context, lecturaSnapshot) {
                              // Mientras se cargan las lecturas
                              if (lecturaSnapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return Center(
                                  child: CircularProgressIndicator(
                                    color: colors.onPrimary,
                                  ),
                                );
                              }
                              // Error al cargar lecturas
                              else if (lecturaSnapshot.hasError) {
                                return Center(
                                  child: Text(
                                    'Error: ${lecturaSnapshot.error}',
                                  ),
                                );
                              }
                              // Si no hay datos
                              else if (!lecturaSnapshot.hasData ||
                                  lecturaSnapshot.data!.isEmpty) {
                                return Center(
                                  child: Text(
                                    'No hay datos',
                                    style: TextStyle(color: colors.onPrimary),
                                  ),
                                );
                              }

                              final lecturas = lecturaSnapshot.data!;

                              // Filtrar lecturas por tipo de sensor (solo humedad)
                              final humedadLecturas = lecturas
                                  .where((l) => l.tipoSensor == 'humedad')
                                  .toList();

                              // Depuración: imprimir lecturas
                              print('Lecturas recibidas (${lecturas.length}):');
                              lecturas.forEach(
                                (l) => print(
                                  'id:${l.id} tipo:${l.tipoSensor} valor:${l.valor}',
                                ),
                              );

                              // Lista con gráfico de humedad
                              return ListView(
                                padding: const EdgeInsets.all(12),
                                children: [
                                  // Gráfico de humedad
                                  Text(
                                    loc.humidity,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleLarge,
                                  ),
                                  SizedBox(
                                    height: 350, // Aumentado para hacer el gráfico más grande
                                    child: _buildChart(
                                      humedadLecturas,
                                      Colors.blueAccent,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
          // Botón para activar/desactivar la bomba (posicionado en la parte inferior)
          Positioned(
            bottom: 20,
            left: 0,
            right: 0,
            child: Center(
              child: FutureBuilder<bool>(
                future: futureEstadoBomba,
                builder: (context, snapshot) {
                  final isOn = snapshot.data ?? false;
                  return ElevatedButton.icon(
                    onPressed: _toggleBomba,
                    icon: Icon(
                      isOn ? Icons.power_off : Icons.power,
                      color: colors.onPrimary,
                    ),
                    label: Text(
                      isOn
                          ? AppLocalizations.of(context).labelApagarBomba
                          : AppLocalizations.of(context).labelEncenderBomba,
                      style: TextStyle(color: colors.onPrimary),
                    ),

                    style: ElevatedButton.styleFrom(
                      backgroundColor: colors.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Construye un gráfico según el tipo seleccionado
  Widget _buildChart(List<LecturaSensor> lecturas, Color color) {
    if (lecturas.isEmpty) return Center(child: Text('No hay datos'));

    // Ordenar lecturas por fecha_registro (ASC) para cronología
    lecturas.sort((a, b) {
      final fechaA = a.fechaRegistro ?? DateTime.fromMillisecondsSinceEpoch(a.id * 1000);
      final fechaB = b.fechaRegistro ?? DateTime.fromMillisecondsSinceEpoch(b.id * 1000);
      return fechaA.compareTo(fechaB);
    });

    // Transformar lecturas a puntos para los gráficos (usar índice como X para simplicidad, pero con títulos espaciados)
    final spots = <FlSpot>[];
    for (int i = 0; i < lecturas.length; i++) {
      final valor = lecturas[i].valor.clamp(0.0, 100.0); // Clamp para humedad (0-100%)
      spots.add(FlSpot(i.toDouble(), valor));
    }

    // Configuración común para títulos (evitar amontonamiento)
    final titlesData = FlTitlesData(
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          interval: (lecturas.length > 10) ? (lecturas.length / 5).roundToDouble() : 1.0, // Muestra ~5 títulos en X
          getTitlesWidget: (value, meta) {
            final index = value.toInt();
            if (index >= 0 && index < lecturas.length) {
              return Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(
                  '${index + 1}', // Número secuencial simple (puedes cambiar a fecha si prefieres)
                  style: const TextStyle(fontSize: 10),
                ),
              );
            }
            return const Text('');
          },
        ),
      ),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          interval: 20.0, // Intervalo cada 20% para humedad (0-100)
          getTitlesWidget: (value, meta) {
            return Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: Text(
                '${value.toInt()}%',
                style: const TextStyle(fontSize: 12),
              ),
            );
          },
        ),
      ),
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    );

    switch (chartType) {
      case 'bar':
        // Gráfico de barras
        return BarChart(
          BarChartData(
            barGroups: spots
                .map(
                  (spot) => BarChartGroupData(
                    x: spot.x.toInt(),
                    barRods: [
                      BarChartRodData(
                        toY: spot.y,
                        color: color,
                        width: 8, // Barras más delgadas para mejor visualización
                      ),
                    ],
                  ),
                )
                .toList(),
            titlesData: titlesData,
            borderData: FlBorderData(show: false),
            gridData: FlGridData(
              show: true,
              drawVerticalLine: true,
              horizontalInterval: 20.0, // Grid horizontal cada 20%
              verticalInterval: (lecturas.length > 10) ? (lecturas.length / 5).roundToDouble() : 1.0,
            ),
          ),
        );

      case 'radialBar':
        // Gráfico radial (tipo PieChart) - Usa el último valor o promedio
        final ultimoValor = lecturas.isNotEmpty ? lecturas.last.valor.clamp(0.0, 100.0) : 0.0;
        final numUltimos = lecturas.length > 5 ? 5 : lecturas.length;
        final ultimos = lecturas.length > numUltimos 
            ? lecturas.sublist(lecturas.length - numUltimos) 
            : lecturas;
        final promedio = ultimos.isNotEmpty 
            ? ultimos.map((l) => l.valor).reduce((a, b) => a + b) / ultimos.length 
            : 0.0;
        final valorUsado = (ultimoValor + promedio) / 2;
        return PieChart(
          PieChartData(
            centerSpaceRadius: 40, // Un poco más grande
            sectionsSpace: 2,
            sections: [
              PieChartSectionData(
                value: valorUsado,
                color: color,
                radius: 60, // Radio más grande para mejor visibilidad
                title: '${valorUsado.toStringAsFixed(1)}%',
                titleStyle: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18, // Texto más grande
                ),
              ),
              PieChartSectionData(
                value: 100 - valorUsado,
                color: Colors.grey.shade300,
                radius: 60,
                title: '',
              ),
            ],
          ),
        );

      default:
        // Gráfico de líneas
        return LineChart(
          LineChartData(
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: true,
                color: color,
                barWidth: 3,
                dotData: FlDotData(
                  show: true,
                  getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
                    radius: 4,
                    color: color,
                    strokeWidth: 2,
                    strokeColor: Colors.white,
                  ),
                ),
                belowBarData: BarAreaData(
                  show: true,
                  color: color.withOpacity(0.3),
                ),
              ),
            ],
            titlesData: titlesData,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: true,
              horizontalInterval: 20.0, // Grid horizontal cada 20%
              verticalInterval: (lecturas.length > 10) ? (lecturas.length / 5).roundToDouble() : 1.0,
            ),
            borderData: FlBorderData(show: false),
          ),
        );
    }
  }
}