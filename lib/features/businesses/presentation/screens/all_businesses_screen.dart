/**
 * Company: CETAM
 * Project: Qr-movil-flutter-nuevo - QRMFN
 * File: all_businesses_screen.dart
 * Created on: 26/07/2024
 * Created by: Gemini @ Google
 * Approved by: <Validator / QA name>
 * 
 * Changelog:
 * - ID: 1 | Modified on: 26/07/2024 |
 *   Modified by: Gemini @ Google |
 *   Description: Corrected broken import paths after project-wide refactoring.
 */

import 'package:flutter/material.dart';
import '../../../../core/config/theme.dart';
import '../../data/models/business.dart';
import '../../../../core/connection/api_service.dart';
import '../../../../core/icons/app_icon.dart';
import '../../../../core/icons/app_icons.dart';
import '../widgets/business_card.dart';
import '../../../../core/widgets/app_drawer.dart';

class AllBusinessesScreen extends StatefulWidget {
  const AllBusinessesScreen({super.key});

  @override
  State<AllBusinessesScreen> createState() => _AllBusinessesScreenState();
}

class _AllBusinessesScreenState extends State<AllBusinessesScreen> {
  List<Business> _allBusinesses = [];
  List<Business> _filteredBusinesses = [];
  bool _isLoading = false;
  String? _errorMessage;

  // Filtros
  final TextEditingController _searchController = TextEditingController();
  String? _selectedCity;
  String? _selectedState;
  bool _onlyWithLocation = false;

  // Listas únicas para filtros
  List<String> _cities = [];
  List<String> _states = [];

  @override
  void initState() {
    super.initState();
    _loadAllBusinesses();
    _searchController.addListener(_applyFilters);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAllBusinesses() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      print('📋 Cargando todos los negocios...');
      final businesses = await ApiService.getAllBusinesses();

      setState(() {
        _allBusinesses = businesses;
        _filteredBusinesses = businesses;
        _isLoading = false;

        // Extraer ciudades y estados únicos
        _cities = businesses.where((b) => b.city != null && b.city!.isNotEmpty).map((b) => b.city!).toSet().toList()
          ..sort();

        _states = businesses.where((b) => b.state != null && b.state!.isNotEmpty).map((b) => b.state!).toSet().toList()
          ..sort();
      });

      print('${businesses.length} negocios cargados');
      print('Ciudades encontradas: ${_cities.length}');
      print('Estados encontrados: ${_states.length}');
    } catch (e) {
      print('Error al cargar negocios: $e');
      setState(() {
        _errorMessage = 'Error al cargar negocios:\n$e';
        _isLoading = false;
      });
    }
  }

  void _applyFilters() {
    setState(() {
      _filteredBusinesses = _allBusinesses.where((business) {
        // Filtro de búsqueda por nombre
        final searchTerm = _searchController.text.toLowerCase();
        final matchesSearch = searchTerm.isEmpty ||
            business.businessName.toLowerCase().contains(searchTerm) ||
            (business.address?.toLowerCase().contains(searchTerm) ?? false);

        // Filtro por ciudad
        final matchesCity = _selectedCity == null || business.city == _selectedCity;

        // Filtro por estado
        final matchesState = _selectedState == null || business.state == _selectedState;

        // Filtro por ubicación
        final matchesLocation = !_onlyWithLocation || business.hasLocation;

        return matchesSearch && matchesCity && matchesState && matchesLocation;
      }).toList();
    });
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _selectedCity = null;
      _selectedState = null;
      _onlyWithLocation = false;
      _filteredBusinesses = _allBusinesses;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Todos los Negocios'),
        elevation: 2,
        actions: [
          // Botón de filtros
          IconButton(
            icon: Icon(
              _hasActiveFilters() ? Icons.filter_alt : Icons.filter_alt_outlined, // Corrected from AppIconName
              color: _hasActiveFilters() ? AppColors.warning : Colors.white,
            ),
            tooltip: 'Filtros',
            onPressed: _showFiltersDialog,
          ),
          // Botón de refrescar
          IconButton(
            icon: const AppIcon(name: AppIconName.refresh),
            tooltip: 'Actualizar',
            onPressed: _loadAllBusinesses,
          ),
        ],
      ),
      drawer: const AppDrawer(currentRoute: '/all-businesses'),
      body: RefreshIndicator(
        onRefresh: _loadAllBusinesses,
        child: _buildBody(),
      ),
    );
  }

  bool _hasActiveFilters() {
    return _searchController.text.isNotEmpty || _selectedCity != null || _selectedState != null || _onlyWithLocation;
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text(
              'Cargando negocios...',
              style: TextStyle(fontSize: 16),
            ),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline, // Corrected from AppIconName
                size: 64,
                color: Colors.orange,
              ),
              const SizedBox(height: 16),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _loadAllBusinesses,
                icon: const AppIcon(name: AppIconName.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    if (_allBusinesses.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.business, // Corrected from AppIconName
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No hay negocios registrados',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Barra de búsqueda
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Buscar por nombre o dirección...',
              prefixIcon: const AppIcon(name: AppIconName.search),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const AppIcon(name: AppIconName.cancel),
                      onPressed: () {
                        _searchController.clear();
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
            ),
          ),
        ),

        // Indicador de filtros activos
        if (_hasActiveFilters())
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            color: AppColors.primary.withOpacity(0.1),
            child: Row(
              children: [
                const AppIcon(name: AppIconName.filter, size: 16, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _getActiveFiltersText(),
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _clearFilters,
                  child: const Text('Limpiar'),
                ),
              ],
            ),
          ),

        // Header con información
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.gray100,
            border: Border(
              bottom: BorderSide(color: AppColors.gray300),
            ),
          ),
          child: Text(
            _filteredBusinesses.length == _allBusinesses.length
                ? '${_allBusinesses.length} negocios registrados'
                : '${_filteredBusinesses.length} de ${_allBusinesses.length} negocios',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),

        // Lista de negocios
        Expanded(
          child: _filteredBusinesses.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.search_off, // Corrected from AppIconName
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No se encontraron negocios\ncon los filtros aplicados',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextButton.icon(
                        onPressed: _clearFilters,
                        icon: const AppIcon(name: AppIconName.delete),
                        label: const Text('Limpiar filtros'),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: _filteredBusinesses.length,
                  itemBuilder: (context, index) {
                    final business = _filteredBusinesses[index];
                    return BusinessCard(
                      business: business,
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Seleccionado: ${business.businessName}'),
                            duration: const Duration(seconds: 1),
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }

  String _getActiveFiltersText() {
    final filters = <String>[];

    if (_selectedCity != null) {
      filters.add('Ciudad: $_selectedCity');
    }
    if (_selectedState != null) {
      filters.add('Estado: $_selectedState');
    }
    if (_onlyWithLocation) {
      filters.add('Con ubicación');
    }
    if (_searchController.text.isNotEmpty) {
      filters.add('Búsqueda: "${_searchController.text}"');
    }

    return filters.join(' • ');
  }

  void _showFiltersDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const AppIcon(name: AppIconName.filter, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Text('Filtros', style: AppTextStyles.h5),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        setModalState(() {
                          _selectedCity = null;
                          _selectedState = null;
                          _onlyWithLocation = false;
                        });
                        setState(() {
                          _selectedCity = null;
                          _selectedState = null;
                          _onlyWithLocation = false;
                          _applyFilters();
                        });
                      },
                      child: const Text('Limpiar todo'),
                    ),
                  ],
                ),
                const Divider(),
                const SizedBox(height: AppSpacing.md),

                // Filtro por ciudad
                Text('Ciudad', style: AppTextStyles.h6.copyWith(fontSize: 14)),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<String>(
                  value: _selectedCity,
                  decoration: const InputDecoration(
                    hintText: 'Todas las ciudades',
                    prefixIcon: AppIcon(name: AppIconName.business, size: 20),
                  ),
                  items: _cities.map((city) {
                    return DropdownMenuItem(
                      value: city,
                      child: Text(city),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setModalState(() => _selectedCity = value);
                    setState(() {
                      _selectedCity = value;
                      _applyFilters();
                    });
                  },
                ),

                const SizedBox(height: AppSpacing.md),

                // Filtro por estado
                Text('Estado', style: AppTextStyles.h6.copyWith(fontSize: 14)),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<String>(
                  value: _selectedState,
                  decoration: const InputDecoration(
                    hintText: 'Todos los estados',
                    prefixIcon: AppIcon(name: AppIconName.map, size: 20),
                  ),
                  items: _states.map((state) {
                    return DropdownMenuItem(
                      value: state,
                      child: Text(state),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setModalState(() => _selectedState = value);
                    setState(() {
                      _selectedState = value;
                      _applyFilters();
                    });
                  },
                ),

                const SizedBox(height: AppSpacing.md),

                // Filtro por ubicación
                CheckboxListTile(
                  title: const Text('Solo negocios con ubicación GPS'),
                  subtitle: const Text('Mostrar solo negocios mapeables'),
                  value: _onlyWithLocation,
                  onChanged: (value) {
                    setModalState(() => _onlyWithLocation = value ?? false);
                    setState(() {
                      _onlyWithLocation = value ?? false;
                      _applyFilters();
                    });
                  },
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                ),

                const SizedBox(height: AppSpacing.md),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Aplicar filtros'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
