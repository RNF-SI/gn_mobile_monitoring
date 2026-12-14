import 'package:flutter/material.dart';
import 'package:gn_mobile_monitoring/domain/model/module_permissions.dart';
import 'package:gn_mobile_monitoring/presentation/widgets/if_can_create.dart';
import 'package:gn_mobile_monitoring/core/helpers/form_config_parser.dart';
import 'package:gn_mobile_monitoring/core/helpers/format_datetime.dart';
import 'package:gn_mobile_monitoring/domain/model/base_site.dart';
import 'package:gn_mobile_monitoring/domain/model/base_visit.dart';
import 'package:gn_mobile_monitoring/domain/model/module_configuration.dart';
import 'package:gn_mobile_monitoring/domain/model/observation.dart';
import 'package:gn_mobile_monitoring/domain/model/observation_detail.dart';
import 'package:gn_mobile_monitoring/domain/model/taxon.dart';
import 'package:gn_mobile_monitoring/presentation/model/module_info.dart';
import 'package:gn_mobile_monitoring/presentation/view/base/detail_page.dart';
import 'package:gn_mobile_monitoring/presentation/view/observation/observation_detail/observation_detail_detail_page.dart';
import 'package:gn_mobile_monitoring/presentation/view/observation/observation_detail/observation_detail_form_page.dart';
import 'package:gn_mobile_monitoring/presentation/view/observation/observation_detail_page.dart';
import 'package:gn_mobile_monitoring/presentation/view/observation/observation_form_page.dart';
import 'package:gn_mobile_monitoring/presentation/view/taxon_detail_page.dart';
import 'package:gn_mobile_monitoring/presentation/viewmodel/observation_detail_viewmodel.dart';
import 'package:gn_mobile_monitoring/presentation/viewmodel/observations_viewmodel.dart';
import 'package:gn_mobile_monitoring/presentation/viewmodel/taxon_service.dart';
import 'package:gn_mobile_monitoring/presentation/widgets/breadcrumb_navigation.dart';
import 'package:gn_mobile_monitoring/presentation/widgets/conflict_info_banner.dart';
import 'package:gn_mobile_monitoring/domain/model/sync_conflict.dart';
import 'package:gn_mobile_monitoring/presentation/view/module/module_detail_page.dart';
import 'package:gn_mobile_monitoring/presentation/view/site/site_detail_page.dart';
import 'package:gn_mobile_monitoring/presentation/view/site_group_detail_page.dart';
import 'package:gn_mobile_monitoring/presentation/view/visit/visit_detail_page.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class ObservationDetailPageBase extends DetailPage {
  final WidgetRef ref;
  final Observation observation;
  final BaseVisit visit;
  final BaseSite site;
  final ModuleInfo? moduleInfo;
  final dynamic fromSiteGroup;
  final ObjectConfig? observationConfig;
  final CustomConfig? customConfig;
  final ObjectConfig? observationDetailConfig;
  final bool isNewObservation;
  final SyncConflict? currentConflict; // Conflit en cours de résolution

  const ObservationDetailPageBase({
    super.key,
    required this.ref,
    required this.observation,
    required this.visit,
    required this.site,
    this.moduleInfo,
    this.fromSiteGroup,
    this.observationConfig,
    this.customConfig,
    this.observationDetailConfig,
    this.isNewObservation = false,
    this.currentConflict,
  });

  @override
  ObservationDetailPageBaseState createState() =>
      ObservationDetailPageBaseState();
}

class ObservationDetailPageBaseState
    extends DetailPageState<ObservationDetailPageBase> {
  Taxon? _taxon;
  bool _isLoadingTaxon = false;
  List<ObservationDetail> _observationDetails = [];
  bool _isLoadingDetails = false;
  Observation? _fullObservation; // Observation avec toutes les données

  @override
  ObjectConfig? get objectConfig => widget.observationConfig;

  @override
  CustomConfig? get customConfig => widget.customConfig;

  @override
  List<String>? get displayProperties =>
      objectConfig?.displayProperties ?? objectConfig?.displayList;

  @override
  Map<String, dynamic> get objectData {
    final obs = _fullObservation ?? widget.observation;
    // Hydrate uniquement les champs "système" stockés sur l'entité (et pas
    // dans la JSON `data`) qu'un utilisateur pourrait voir listés dans le
    // `displayProperties` du module : ID et FK. On évite les champs déjà
    // rendus par le bandeau d'info (cd_nom, commentaires, dates) pour ne pas
    // dupliquer leur affichage.
    return {
      if (obs.data != null) ...obs.data!,
      'id_observation': obs.idObservation,
      if (obs.idBaseVisit != null) 'id_base_visit': obs.idBaseVisit,
      if (obs.idDigitiser != null) 'id_digitiser': obs.idDigitiser,
    };
  }

  @override
  String get propertiesTitle => 'Données spécifiques de l\'observation';

  @override
  bool get separateEmptyFields => true;

  @override
  List<String> get childrenTypes =>
      widget.observationDetailConfig != null ? ['observation_detail'] : [];

  @override
  void initState() {
    super.initState();
    // Initialiser avec l'observation passée en paramètre
    _fullObservation = widget.observation;
    // Le chargement se fera une fois que le service aura été injecté par la classe parent
  }
  
  // Charger les détails de l'observation depuis la base de données
  void _loadObservationData() async {
    final observationsViewModel = widget.ref.read(
      observationsProvider(widget.visit.idBaseVisit).notifier
    );
    
    final updatedObservation = await observationsViewModel
        .getObservationById(widget.observation.idObservation);
    
    if (mounted) {
      // Mettre à jour l'état local avec l'observation rechargée
      setState(() {
        _fullObservation = updatedObservation;
      });
      
      // Recharger le taxon et les détails d'observation
      _loadTaxonData();
      _loadObservationDetails();
    }
  }

  // Cette méthode sera appelée après l'injection des dépendances
  void startLoadingData() {
    _loadTaxonData();
    _loadObservationDetails();
  }

  // Méthode pour mettre à jour l'observation depuis la page parent
  void updateObservation(Observation newObservation) {
    setState(() {
      // Forcer la reconstruction du widget avec la nouvelle observation
    });
    _loadTaxonData();
  }

  // Service d'accès aux taxons (pourra être injecté par la classe parente)
  late TaxonService taxonService;

  Future<void> _loadTaxonData() async {
    final observation = _fullObservation ?? widget.observation;
    if (observation.cdNom != null) {
      setState(() {
        _isLoadingTaxon = true;
      });

      try {
        // Utiliser le service injecté
        final taxon =
            await taxonService.getTaxonByCdNom(observation.cdNom!);

        if (mounted) {
          setState(() {
            _taxon = taxon;
            _isLoadingTaxon = false;
          });
        }
      } catch (error) {
        if (mounted) {
          setState(() {
            _isLoadingTaxon = false;
          });
        }
      }
    }
  }

  Future<void> _loadObservationDetails() async {
    if (widget.observationDetailConfig == null) return;

    setState(() {
      _isLoadingDetails = true;
    });

    try {
      final observation = _fullObservation ?? widget.observation;
      // Récupérer les détails d'observation via le ViewModel
      final detailsProvider =
          observationDetailsProvider(observation.idObservation);

      // Forcer un chargement initial si nécessaire
      await widget.ref.read(detailsProvider.notifier).loadObservationDetails();

      // Récupérer les résultats directement du provider
      final result = widget.ref.read(detailsProvider);

      if (mounted) {
        setState(() {
          if (result is AsyncData<List<ObservationDetail>>) {
            _observationDetails = result.value;
          } else {
            _observationDetails = [];
          }
          _isLoadingDetails = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingDetails = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors du chargement des détails: $e')),
        );
      }
    }
  }

  @override
  List<BreadcrumbItem> getBreadcrumbItems() {
    final items = <BreadcrumbItem>[];

    if (widget.moduleInfo != null) {
      // Récupérer les labels configurés
      final String siteLabel =
          widget.moduleInfo?.module.complement?.configuration?.site?.label ??
              'Site';
      final String visitLabel =
          widget.moduleInfo?.module.complement?.configuration?.visit?.label ??
              'Visite';
      final String groupLabel = widget.moduleInfo?.module.complement
              ?.configuration?.sitesGroup?.label ??
          'Groupe';
      final String observationLabel = widget.moduleInfo?.module.complement
              ?.configuration?.observation?.label ??
          'Observation';

      // Module
      items.add(
        BreadcrumbItem(
          label: 'Module',
          value: widget.moduleInfo!.module.moduleLabel ?? 'Module',
          onTap: () {
            // Naviguer vers le module en revenant à la racine puis en naviguant
            Navigator.of(context).popUntil((route) => route.isFirst);
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => ModuleDetailPage(
                  moduleInfo: widget.moduleInfo!,
                ),
              ),
            );
          },
        ),
      );

      // Groupe de site (si disponible)
      if (widget.fromSiteGroup != null) {
        items.add(
          BreadcrumbItem(
            label: groupLabel,
            value: widget.fromSiteGroup.sitesGroupName ??
                widget.fromSiteGroup.sitesGroupCode ??
                'Groupe',
            onTap: () {
              // Naviguer vers le groupe de sites
              Navigator.of(context).popUntil((route) => route.isFirst);
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => SiteGroupDetailPage(
                    siteGroup: widget.fromSiteGroup,
                    moduleInfo: widget.moduleInfo!,
                  ),
                ),
              );
            },
          ),
        );
      }

      // Site
      items.add(
        BreadcrumbItem(
          label: siteLabel,
          value: widget.site.baseSiteName ?? widget.site.baseSiteCode ?? 'Site',
          onTap: () {
            // Naviguer vers la page du site
            Navigator.of(context).popUntil((route) => route.isFirst);
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => SiteDetailPage(
                  site: widget.site,
                  moduleInfo: widget.moduleInfo!,
                  fromSiteGroup: widget.fromSiteGroup,
                ),
              ),
            );
          },
        ),
      );

      // Visite
      items.add(
        BreadcrumbItem(
          label: visitLabel,
          value: formatDateString(widget.visit.visitDateMin),
          onTap: () {
            // Naviguer vers la page de la visite (juste remonter d'un niveau)
            Navigator.of(context).pop();
          },
        ),
      );

      // Observation (actuelle)
      items.add(
        BreadcrumbItem(
          label: observationLabel,
          value: _taxon?.lbNom ??
              'Observation ${(_fullObservation ?? widget.observation).idObservation}',
        ),
      );
    }

    return items;
  }

  @override
  PreferredSizeWidget buildAppBar() {
    return AppBar(
      title: Text(getTitle()),
      actions: [
        IfCanCreate(
          moduleId: widget.moduleInfo?.module.id,
          object: PermissionObject.visit,
          child: IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              _navigateToNewObservation();
            },
            tooltip: 'Nouvelle observation',
          ),
        ),
        // Séparateur visuel
        Container(
          height: 24,
          width: 1,
          color: Colors.grey.withOpacity(0.5),
          margin: const EdgeInsets.symmetric(horizontal: 8),
        ),

        IconButton(
          icon: const Icon(Icons.edit),
          onPressed: () {
            if (widget.observationConfig != null) {
              // Préparer les informations pour le fil d'Ariane
              final String? moduleName = widget.moduleInfo?.module.moduleLabel;
              final String siteLabel = widget.moduleInfo?.module.complement
                      ?.configuration?.site?.label ??
                  'Site';
              final String? siteName =
                  widget.site.baseSiteName ?? widget.site.baseSiteCode;
              final String visitLabel = widget.moduleInfo?.module.complement
                      ?.configuration?.visit?.label ??
                  'Visite';
              final String visitDate =
                  formatDateString(widget.visit.visitDateMin);

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ObservationFormPage(
                    visitId: widget.visit.idBaseVisit,
                    observationConfig: widget.observationConfig!,
                    customConfig: widget.customConfig,
                    moduleId: widget.moduleInfo?.module.id,
                    observation: _fullObservation ?? widget.observation,
                    moduleName: moduleName,
                    siteLabel: siteLabel,
                    siteName: siteName,
                    visitLabel: visitLabel,
                    visitDate: visitDate,
                  ),
                ),
              ).then((_) {
                // Rafraîchir les données après édition
                widget.ref
                    .read(observationsProvider(widget.visit.idBaseVisit).notifier)
                    .loadObservations();
                
                // Recharger les données de l'observation
                _loadObservationData();
              });
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Configuration d\'observation non disponible'),
                ),
              );
            }
          },
        ),
        IconButton(
          icon: const Icon(Icons.delete, color: Colors.red),
          onPressed: () {
            _showDeleteObservationConfirmationDialog();
          },
        ),
      ],
    );
  }

  @override
  String getTitle() {
    return _taxon?.lbNom ?? 'Détails de l\'observation';
  }

  @override
  Widget buildBaseContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Afficher le bandeau de conflit si présent
          if (widget.currentConflict != null)
            ConflictInfoBanner(conflict: widget.currentConflict!),
          // Taxon Information
          _buildTaxonInfoCard(),

          const SizedBox(height: 16),

          // Informations générales
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Informations générales',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  _buildInfoRow(
                      'ID', (_fullObservation ?? widget.observation).idObservation.toString()),
                  _buildInfoRow('Date d\'observation',
                      formatDateString(widget.visit.visitDateMin)),
                  _buildInfoRow(
                      'Date de création',
                      (_fullObservation ?? widget.observation).metaCreateDate != null
                          ? formatDateString((_fullObservation ?? widget.observation).metaCreateDate!)
                          : 'Non spécifiée'),
                  if ((_fullObservation ?? widget.observation).metaUpdateDate != null &&
                      (_fullObservation ?? widget.observation).metaUpdateDate !=
                          (_fullObservation ?? widget.observation).metaCreateDate)
                    _buildInfoRow('Dernière modification',
                        formatDateString((_fullObservation ?? widget.observation).metaUpdateDate!)),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Commentaires
          if ((_fullObservation ?? widget.observation).comments != null &&
              (_fullObservation ?? widget.observation).comments!.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Commentaires',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    Text((_fullObservation ?? widget.observation).comments ?? 'Aucun commentaire'),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 16),

          // Données spécifiques
          if ((_fullObservation ?? widget.observation).data != null &&
              (_fullObservation ?? widget.observation).data!.isNotEmpty)
            buildPropertiesWidget(),
        ],
      ),
    );
  }

  @override
  Widget? buildChildrenContent() {
    // Si la configuration des détails d'observation existe, afficher la section
    // même si la liste est vide (pour pouvoir ajouter de nouveaux détails)
    if (widget.observationDetailConfig == null) {
      return null;
    }

    return _buildObservationDetailsSection();
  }

  Widget _buildObservationDetailsSection() {
    // Utiliser une approche similaire à un TabBar mais sans les problèmes de controller
    return Column(
      children: [
        // En-tête avec le style similaire à un TabBar
        Container(
          color: Theme.of(context).primaryColor.withOpacity(0.1),
          padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
          alignment: Alignment.centerLeft,
          child: Text(
            widget.observationDetailConfig?.label ??
                'Détails de l\'observation',
            style: TextStyle(
              color: Theme.of(context).primaryColor,
              fontWeight: FontWeight.bold,
              fontSize: 16.0,
            ),
          ),
        ),

        // Tableau des détails d'observation
        Expanded(
          child: _buildObservationDetailsTable(),
        ),
      ],
    );
  }

  Widget _buildObservationDetailsTable() {
    // Bouton d'ajout de détail d'observation
    Widget addDetailButton = ElevatedButton.icon(
      onPressed: () {
        _showAddObservationDetailForm();
      },
      icon: const Icon(Icons.add),
      label: const Text('Ajouter'),
    );

    // Message lorsqu'il n'y a pas de détails
    Widget emptyMessage = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.format_list_bulleted, size: 48, color: Colors.grey),
        const SizedBox(height: 16),
        Text(
          'Aucun détail d\'observation enregistré',
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey.shade700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Cliquez sur "Ajouter" pour créer un nouveau détail',
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );

    if (_isLoadingDetails) {
      return const Center(child: CircularProgressIndicator());
    }

    // Déterminer les colonnes à afficher pour les détails d'observation
    List<String> standardColumns = ['actions'];

    // Récupérer le premier élément pour auto-détecter les propriétés
    Map<String, dynamic>? firstItemData =
        _observationDetails.isNotEmpty ? _observationDetails.first.data : null;

    List<String> displayColumns = determineDataColumns(
      standardColumns: standardColumns,
      itemConfig: widget.observationDetailConfig,
      firstItemData: firstItemData,
      filterMetaColumns: true,
    );

    // Créer les colonnes du DataTable
    List<DataColumn> columns = buildDataColumns(
      columns: displayColumns,
      itemConfig: widget.observationDetailConfig,
      predefinedLabels: {
        'actions': 'Actions',
        'hauteur_strate': 'Strate',
        'denombrement': 'Dénombrement',
      },
    );

    // Construire les lignes de données
    List<DataRow> rows = [];
    if (_observationDetails.isNotEmpty) {
      // Générer le schéma pour le formatage des cellules
      Map<String, dynamic> schema = {};
      if (widget.observationDetailConfig != null) {
        schema = FormConfigParser.generateUnifiedSchema(
            widget.observationDetailConfig!, widget.customConfig);
      }

      rows = _observationDetails.map((detail) {
        return DataRow(
          cells: displayColumns.map((column) {
            // Colonne d'actions
            if (column == 'actions') {
              return DataCell(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.visibility, size: 20),
                      onPressed: () {
                        _navigateToDetailPage(detail);
                      },
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 40,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit, size: 20),
                      onPressed: () {
                        _showEditObservationDetailForm(detail);
                      },
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 40,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, size: 20),
                      onPressed: () {
                        _showDeleteConfirmation(detail);
                      },
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 40,
                      ),
                    ),
                  ],
                ),
              );
            }

            // Récupérer la valeur depuis les données
            dynamic rawValue;
            if (detail.data.containsKey(column)) {
              rawValue = detail.data[column];
            }

            // Formater la valeur et créer la cellule
            String displayValue = formatDataCellValue(
              rawValue: rawValue,
              columnName: column,
              schema: schema,
            );

            return buildFormattedDataCell(
              value: displayValue,
              enableTooltip: true,
            );
          }).toList(),
        );
      }).toList();
    }

    // Utiliser la méthode factorisée buildDataTable
    return buildDataTable(
      columns: columns,
      rows: rows,
      showSearch: false, // Pas de recherche pour les details
      headerActions: IfCanCreate(
        moduleId: widget.moduleInfo?.module.id,
        object: PermissionObject.visit,
        child: addDetailButton,
      ),
      emptyMessage: emptyMessage,
      isLoading: false,
    );
  }

  void _navigateToDetailPage(ObservationDetail detail) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ObservationDetailDetailPage(
          observationDetail: detail,
          config: widget.observationDetailConfig!,
          customConfig: widget.customConfig,
          index: _observationDetails.indexOf(detail) + 1,
        ),
      ),
    );
  }

  void _showAddObservationDetailForm() {
    // Vérifier que la configuration est disponible
    if (widget.observationDetailConfig == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Configuration non disponible')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ObservationDetailFormPage(
          observationDetail: widget.observationDetailConfig,
          observation: _fullObservation ?? widget.observation,
          customConfig: widget.customConfig,
        ),
      ),
    ).then((_) {
      // Recharger les détails après l'ajout
      _loadObservationDetails();
    });
  }

  void _showEditObservationDetailForm(ObservationDetail detail) {
    // Vérifier que la configuration est disponible
    if (widget.observationDetailConfig == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Configuration non disponible')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ObservationDetailFormPage(
          observationDetail: widget.observationDetailConfig,
          observation: _fullObservation ?? widget.observation,
          customConfig: widget.customConfig,
          existingDetail: detail,
        ),
      ),
    ).then((_) {
      // Recharger les détails après l'édition
      _loadObservationDetails();
    });
  }

  void _showDeleteConfirmation(ObservationDetail detail) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmation'),
        content: const Text(
            'Voulez-vous vraiment supprimer ce détail d\'observation?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _deleteObservationDetail(detail);
            },
            child: const Text('Supprimer', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _deleteObservationDetail(ObservationDetail detail) async {
    try {
      final detailsProvider =
          observationDetailsProvider((_fullObservation ?? widget.observation).idObservation);

      // Vérifier si l'ID existe
      if (detail.idObservationDetail == null) {
        throw Exception("Identifiant du détail non disponible");
      }

      // Appeler la méthode de suppression
      final success = await widget.ref
          .read(detailsProvider.notifier)
          .deleteObservationDetail(detail.idObservationDetail!);

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Détail supprimé avec succès')),
          );

          // Recharger les détails après la suppression
          _loadObservationDetails();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Échec de la suppression du détail'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la suppression: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildTaxonInfoCard() {
    if (_isLoadingTaxon) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (_taxon == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Taxon',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Text(
                (_fullObservation ?? widget.observation).cdNom != null
                    ? 'Taxon non trouvé (CD_NOM: ${(_fullObservation ?? widget.observation).cdNom})'
                    : 'Aucun taxon associé',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => TaxonDetailPage(taxon: _taxon!),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Taxon',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(
                    icon: const Icon(Icons.launch),
                    tooltip: 'Voir les détails du taxon',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => TaxonDetailPage(taxon: _taxon!),
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _taxon!.lbNom ?? 'Non spécifié',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  fontStyle: FontStyle.italic,
                ),
              ),
              if (_taxon!.nomVern != null && _taxon!.nomVern!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Text(
                    _taxon!.nomVern!,
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
              const SizedBox(height: 8),
              if (_taxon!.regne != null || _taxon!.classe != null)
                Text(
                  [
                    if (_taxon!.regne != null) 'Règne: ${_taxon!.regne}',
                    if (_taxon!.classe != null) 'Classe: ${_taxon!.classe}',
                  ].join(' • '),
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  /// Affiche la boîte de dialogue de confirmation pour la suppression de l'observation
  void _showDeleteObservationConfirmationDialog() async {
    // Compter les détails d'observation associés
    final detailsCount = _observationDetails.length;
    
    String message = 'Êtes-vous sûr de vouloir supprimer cette observation ?';
    if (detailsCount > 0) {
      message += '\n\nAttention : Les $detailsCount détail(s) d\'observation associé(s) seront également supprimé(s).';
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _deleteObservation();
    }
  }

  /// Navigue vers le formulaire de nouvelle observation en préservant le fil d'Ariane
  void _navigateToNewObservation() {
    // Vérifier que la configuration d'observation est disponible
    if (widget.observationConfig == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Configuration d\'observation non disponible'),
        ),
      );
      return;
    }

    // Préparer les informations pour le fil d'Ariane
    final String? moduleName = widget.moduleInfo?.module.moduleLabel;
    final String siteLabel = widget.moduleInfo?.module.complement
            ?.configuration?.site?.label ??
        'Site';
    final String? siteName =
        widget.site.baseSiteName ?? widget.site.baseSiteCode;
    final String visitLabel = widget.moduleInfo?.module.complement
            ?.configuration?.visit?.label ??
        'Visite';
    final String visitDate =
        formatDateString(widget.visit.visitDateMin);

    // Naviguer vers le formulaire de nouvelle observation
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ObservationFormPage(
          visitId: widget.visit.idBaseVisit,
          observationConfig: widget.observationConfig!,
          customConfig: widget.customConfig,
          moduleId: widget.moduleInfo?.module.id,
          // Paramètres pour maintenir le fil d'Ariane
          moduleName: moduleName,
          siteLabel: siteLabel,
          siteName: siteName,
          visitLabel: visitLabel,
          visitDate: visitDate,
          visit: widget.visit,
          site: widget.site,
          moduleInfo: widget.moduleInfo,
          fromSiteGroup: widget.fromSiteGroup,
          observationDetailConfig: widget.observationDetailConfig,
          // Pas d'observation existante (mode création)
          observation: null,
        ),
      ),
    ).then((result) {
      // Si une nouvelle observation a été créée, rafraîchir la liste des observations
      // pour que la navigation entre observations soit à jour
      if (result == true) {
        widget.ref
            .read(observationsProvider(widget.visit.idBaseVisit).notifier)
            .loadObservations();
      }
      // Note: Pas besoin de recharger l'observation actuelle car elle n'a pas changé
    });
  }

  /// Supprime l'observation actuelle
  Future<void> _deleteObservation() async {
    try {
      final observationsViewModel = widget.ref.read(
        observationsProvider(widget.visit.idBaseVisit).notifier,
      );

      final success = await observationsViewModel.deleteObservation(
        (_fullObservation ?? widget.observation).idObservation,
      );

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Observation supprimée avec succès')),
          );
          
          // Retourner à la page précédente (visite) après suppression
          Navigator.of(context).pop();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Échec de la suppression de l\'observation'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la suppression: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
