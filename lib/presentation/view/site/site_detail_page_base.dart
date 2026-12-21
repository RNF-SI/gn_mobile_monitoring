import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:gn_mobile_monitoring/domain/model/module_permissions.dart';
import 'package:gn_mobile_monitoring/presentation/viewmodel/module_permissions_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gn_mobile_monitoring/core/helpers/form_config_parser.dart';
import 'package:gn_mobile_monitoring/domain/domain_module.dart';
import 'package:latlong2/latlong.dart';
import 'package:gn_mobile_monitoring/core/helpers/format_datetime.dart';
import 'package:gn_mobile_monitoring/domain/model/base_site.dart';
import 'package:gn_mobile_monitoring/domain/model/base_visit.dart';
import 'package:gn_mobile_monitoring/domain/model/module_configuration.dart';
import 'package:gn_mobile_monitoring/domain/model/site_complement.dart';
import 'package:gn_mobile_monitoring/domain/model/site_visit_stats.dart';
import 'package:gn_mobile_monitoring/domain/model/sync_conflict.dart';
import 'package:gn_mobile_monitoring/presentation/model/module_info.dart';
import 'package:gn_mobile_monitoring/presentation/view/base/detail_page.dart';
import 'package:gn_mobile_monitoring/presentation/view/map/location_picker_page.dart';
import 'package:gn_mobile_monitoring/presentation/view/module/module_detail_page.dart';
import 'package:gn_mobile_monitoring/presentation/view/visit/visit_detail_page.dart';
import 'package:gn_mobile_monitoring/presentation/view/visit/visit_form_page.dart';
import 'package:gn_mobile_monitoring/presentation/view/site/site_form_page.dart';
import 'package:gn_mobile_monitoring/presentation/viewmodel/site_visits_viewmodel.dart';
import 'package:gn_mobile_monitoring/presentation/widgets/breadcrumb_navigation.dart';
import 'package:gn_mobile_monitoring/presentation/widgets/conflict_info_banner.dart';
import 'package:gn_mobile_monitoring/presentation/widgets/map/location_preview_header.dart';

class SiteDetailPageBase extends DetailPage {
  final WidgetRef ref;
  final BaseSite site;
  final ModuleInfo? moduleInfo;
  final dynamic fromSiteGroup;
  final SyncConflict? currentConflict;

  const SiteDetailPageBase({
    super.key,
    required this.ref,
    required this.site,
    this.moduleInfo,
    this.fromSiteGroup,
    this.currentConflict,
  });

  @override
  SiteDetailPageBaseState createState() => SiteDetailPageBaseState();
}

class SiteDetailPageBaseState extends DetailPageState<SiteDetailPageBase>
    with SingleTickerProviderStateMixin {
  // Variables pour la gestion des onglets et des visites
  TabController? _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  List<dynamic> _visitsFiltered = [];

  /// Copie mutable du site affiché. Initialisée depuis `widget.site` mais
  /// rafraîchie depuis la base après une édition — nécessaire car la page
  /// de détail reste dans le nav stack pendant l'édition et se rebuild
  /// avec un widget.site potentiellement périmé lorsque l'utilisateur
  /// revient dessus.
  late BaseSite _site;

  /// Position GPS actuelle, chargée en arrière-plan et passée au
  /// LocationPreviewHeader pour afficher un marker "vous êtes ici".
  LatLng? _userPosition;

  // Nous n'avons plus besoin de stocker le ViewModel dans une variable d'instance
  // ni d'avoir des fonctions d'encapsulation, car nous accéderons directement au provider

  @override
  ObjectConfig? get objectConfig =>
      widget.moduleInfo?.module.complement?.configuration?.site;

  @override
  CustomConfig? get customConfig =>
      widget.moduleInfo?.module.complement?.configuration?.custom;

  @override
  List<String>? get displayProperties {
    final base = objectConfig?.displayProperties;
    if (base == null || base.isEmpty) return base;
    // On affiche systématiquement les stats locales (calculées depuis
    // t_base_visits) à la fin des propriétés du site, même si le module ne
    // les a pas mises dans `display_properties`. Le formulaire les exclut
    // (champ calculé), mais le détail mérite de les montrer.
    final result = List<String>.from(base);
    // Champs propres aux types de site (#215) : ceux des types du site sont
    // ajoutés, comme l'onglet « Propriétés spécifiques » du web ; ceux des
    // autres types ne sont pas affichés.
    final typeFields = _siteTypeFields();
    result.removeWhere(
        (name) => typeFields.containsKey(name) && !typeFields[name]!);
    for (final entry in typeFields.entries) {
      if (entry.value && !result.contains(entry.key)) result.add(entry.key);
    }
    if (!result.contains('nb_visits')) result.add('nb_visits');
    if (!result.contains('last_visit')) result.add('last_visit');
    return result;
  }

  /// Champs propres à des types de site (`id_types_site`), associés à vrai
  /// si l'un de ces types est celui du site.
  Map<String, bool> _siteTypeFields() {
    final types = objectData['types_site'];
    final siteTypes = (types is List ? types : const [])
        .map((t) => t.toString())
        .toSet();
    return {
      for (final entry in (objectConfig?.specific ?? const {}).entries)
        if (entry.value is Map &&
            entry.value['id_types_site'] is List &&
            entry.value['type_widget'] != 'html')
          entry.key: (entry.value['id_types_site'] as List)
              .any((t) => siteTypes.contains(t.toString())),
    };
  }

  // Site complement data pour le site courant
  SiteComplement? _siteComplement;

  /// Stats locales du site (nb_visits + last_visit) issues de t_base_visits.
  /// Chargées en initState et injectées dans `objectData` pour s'afficher
  /// dans la section "Propriétés du site" du détail.
  SiteVisitStats? _visitStats;

  /// Nombre d'observations par visite pour le module courant. Utilisé pour
  /// alimenter la colonne `nb_observations` du tableau de visites quand le
  /// module la déclare dans son `display_list`. Clé = idBaseVisit.
  Map<int, int> _observationCountByVisitId = {};

  /// Noms des observateurs des visites du tableau (listes UsersHub du
  /// module), comme la colonne « Observateurs » du web (#258).
  final Map<int, String> _observerNamesById = {};
  final Set<int> _requestedObserverIds = {};

  @override
  Map<String, dynamic> get objectData {
    final Map<String, dynamic> data = {};

    // Ajouter les champs de base du site
    if (_site.baseSiteCode != null) {
      data['base_site_code'] = _site.baseSiteCode;
    }
    if (_site.baseSiteName != null) {
      data['base_site_name'] = _site.baseSiteName;
    }
    if (_site.baseSiteDescription != null) {
      data['base_site_description'] = _site.baseSiteDescription;
    }
    if (_site.firstUseDate != null) {
      data['first_use_date'] = _site.firstUseDate!.toString();
    }

    // Ajouter les données du complément si présentes
    if (_siteComplement?.data != null) {
      try {
        Map<String, dynamic> complementData = {};
        // Tenter de parser le JSON si c'est au format chaîne
        if (_siteComplement!.data is String) {
          complementData = Map<String, dynamic>.from(
              jsonDecode(_siteComplement!.data as String));
        } else {
          // Sinon, essayer de le convertir directement
          complementData =
              Map<String, dynamic>.from(_siteComplement!.data as Map);
        }
        // Fusionner les données du complément (elles écrasent les champs de base si présents)
        data.addAll(complementData);
      } catch (e) {
        debugPrint('Erreur lors du décodage des données du site: $e');
      }
    }

    // Stats locales calculées : on injecte les valeurs même nulles pour que
    // le label "Nb. de passages" / "Dernier passage" apparaisse en
    // "Non renseigné" si aucune visite, plutôt que d'être absent.
    data['nb_visits'] = _visitStats?.nbVisits ?? 0;
    data['last_visit'] = _visitStats?.lastVisit?.toIso8601String();

    return data;
  }

  @override
  String get propertiesTitle => 'Propriétés du site';

  @override
  bool get separateEmptyFields => true;

  @override
  void initState() {
    super.initState();
    _site = widget.site;
    _initializeTabController();
    _loadSiteComplement();
    _loadUserPosition();
    _loadVisitStats();
  }

  /// Charge en parallèle :
  /// - les stats du site (nb_visits + last_visit) pour les propriétés ;
  /// - le compte d'observations par visite pour la colonne `nb_observations`
  ///   du tableau de visites.
  Future<void> _loadVisitStats() async {
    final moduleId = widget.moduleInfo?.module.id;
    if (moduleId == null) return;
    try {
      final results = await Future.wait([
        widget.ref.read(getVisitStatsForModuleUseCaseProvider).execute(moduleId),
        widget.ref
            .read(getObservationCountByVisitUseCaseProvider)
            .execute(moduleId),
      ]);
      if (!mounted) return;
      setState(() {
        _visitStats = (results[0] as Map<int, SiteVisitStats>)[_site.idBaseSite];
        _observationCountByVisitId = results[1] as Map<int, int>;
      });
    } catch (e) {
      debugPrint('Erreur lors du chargement des stats du site: $e');
    }
  }

  /// Charge les noms des observateurs pas encore demandés. Appelé pendant la
  /// construction du tableau : la lecture se fait après l'image en cours.
  void _requestObserverNames(Iterable<int> ids) {
    final missing = ids.where(_requestedObserverIds.add).toList();
    if (missing.isEmpty) return;
    Future(() async {
      try {
        final names = await widget.ref
            .read(getObserverNamesUseCaseProvider)
            .execute(missing);
        if (mounted) setState(() => _observerNamesById.addAll(names));
      } catch (e) {
        debugPrint('Erreur lors du chargement des observateurs: $e');
      }
    });
  }

  /// Charge le complément du site depuis la base de données
  Future<void> _loadSiteComplement() async {
    try {
      final complement = await widget.ref
          .read(getSiteComplementsUseCaseProvider)
          .executeForSite(_site.idBaseSite);

      if (mounted) {
        setState(() {
          _siteComplement = complement;
        });
      }
    } catch (e) {
      debugPrint('Erreur lors du chargement du complément du site: $e');
    }
  }

  /// Recharge le site depuis la base. Appelé au retour de l'édition pour
  /// éviter que la page — qui reste dans le nav stack pendant l'édition —
  /// ne rende une version périmée de `widget.site`.
  Future<void> _refreshSiteFromDb() async {
    try {
      final updated = await widget.ref
          .read(getSiteByIdUseCaseProvider)
          .execute(_site.idBaseSite);
      if (!mounted || updated == null) return;
      setState(() => _site = updated);
      await _loadSiteComplement();
      await _loadVisitStats();
    } catch (e) {
      debugPrint('Erreur lors du rafraîchissement du site: $e');
    }
  }

  Future<void> _loadUserPosition() async {
    try {
      final result = await widget.ref
          .read(getUserLocationUseCaseProvider)
          .execute();
      if (mounted && result != null) {
        setState(() => _userPosition = result.position);
      }
    } catch (_) {
      // GPS indisponible — le marker "vous êtes ici" ne s'affichera pas.
    }
  }

  // Cette méthode sera appelée une fois que les dépendances sont injectées
  void startLoadingData() {
    // Force le rechargement des visites en utilisant le provider directement
    try {
      if (widget.moduleInfo?.module.id != null) {
        // Paramètres pour le provider
        final params = (_site.idBaseSite, widget.moduleInfo!.module.id);

        // Accéder au SiteVisitsViewModel directement via le provider et appeler loadVisits()
        widget.ref
            .read(siteVisitsViewModelProvider(params).notifier)
            .loadVisits();

        // Invalider le provider pour forcer un rechargement complet
        widget.ref.invalidate(siteVisitsViewModelProvider(params));
      }
    } catch (e) {
      debugPrint('Erreur lors du chargement des visites: $e');
    }
  }

  void _initializeTabController() {
    // Initialiser le TabController avec une seule tab "Visites"
    _tabController = TabController(length: 1, vsync: this);
  }

  @override
  void dispose() {
    _tabController?.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  List<BreadcrumbItem> getBreadcrumbItems() {
    final items = <BreadcrumbItem>[];

    if (widget.moduleInfo != null) {
      // Module
      items.add(
        BreadcrumbItem(
          label: 'Module',
          value: widget.moduleInfo!.module.moduleLabel ?? 'Module',
          onTap: () {
            // Naviguer vers le module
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
        // Récupérer le label configuré
        final String groupLabel = widget.moduleInfo?.module.complement
                ?.configuration?.sitesGroup?.label ??
            'Groupe';

        items.add(
          BreadcrumbItem(
            label: groupLabel,
            value: widget.fromSiteGroup.sitesGroupName ??
                widget.fromSiteGroup.sitesGroupCode ??
                'Groupe',
            onTap: () {
              // Naviguer vers le groupe de sites (juste remonter d'un niveau)
              Navigator.of(context).pop();
            },
          ),
        );
      }

      // Site actuel (pas de navigation car page courante)
      // Récupérer le label configuré
      final String siteLabel =
          widget.moduleInfo?.module.complement?.configuration?.site?.label ??
              'Site';

      items.add(
        BreadcrumbItem(
          label: siteLabel,
          value: _site.baseSiteName ?? _site.baseSiteCode ?? 'Site',
        ),
      );
    }

    return items;
  }

  @override
  PreferredSizeWidget buildAppBar() {
    final isLocal = _site.isLocal == true;
    final isSynced = _site.serverSiteId != null;
    final canEdit = isLocal && !isSynced;

    return AppBar(
      title: Text(getTitle()),
      // Actions pour éditer (uniquement si le site est local et non synchronisé)
      actions: [
        if (canEdit)
          IconButton(
            key: const Key('edit-site-button'),
            icon: const Icon(Icons.edit),
            tooltip: 'Modifier le site',
            onPressed: () {
              final siteConfig = widget.moduleInfo?.module.complement?.configuration?.site;
              if (siteConfig != null) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SiteFormPage(
                      site: _site,
                      siteConfig: siteConfig,
                      customConfig: widget.moduleInfo?.module.complement?.configuration?.custom,
                      moduleId: widget.moduleInfo?.module.id,
                      moduleInfo: widget.moduleInfo,
                      siteGroup: widget.fromSiteGroup,
                    ),
                  ),
                ).then((_) {
                  // Rafraîchir le site depuis la DB : pendant l'édition,
                  // SiteFormWrapper a pu faire `pushReplacement` vers une
                  // nouvelle page de détail, mais celle-ci (sous-jacente
                  // dans le stack) a gardé l'ancien widget.site. On lit
                  // la version fraîche pour que la mini-carte et les
                  // propriétés reflètent l'édition quand l'utilisateur
                  // revient ici via "retour".
                  _refreshSiteFromDb();
                });
              }
            },
          )
        else
          IconButton(
            icon: const Icon(Icons.lock_outline),
            tooltip: isSynced
                ? 'Ce site n\'est pas modifiable sur le téléphone'
                : 'Ce site n\'est pas modifiable sur le téléphone',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    isSynced
                        ? 'Ce site a été envoyé au serveur : il se modifie désormais depuis GeoNature (web), pour rester cohérent avec le serveur.'
                        : 'Ce site vient du serveur : il se modifie depuis GeoNature (web). Seuls les sites créés sur le téléphone et pas encore envoyés sont modifiables ici.',
                  ),
                  duration: const Duration(seconds: 6),
                ),
              );
            },
          ),
      ],
    );
  }

  @override
  String getTitle() {
    return _site.baseSiteName ??
        _site.baseSiteCode ??
        'Détails du site';
  }

  @override
  Widget? buildChildrenContent() {
    if (_tabController == null) return null;

    return Column(
      children: [
        // TabBar utilisant la méthode factorisée
        buildTabBar(
          tabController: _tabController!,
          tabs: const [
            Tab(text: 'Visites'),
          ],
        ),

        // Visites en bas avec TabBarView - prend tout l'espace restant
        Expanded(
          child: TabBarView(
            controller: _tabController!,
            children: [
              _buildVisitsTab(),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget buildBaseContent() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Afficher le bandeau de conflit si présent
          if (widget.currentConflict != null)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: ConflictInfoBanner(conflict: widget.currentConflict!),
            ),

          // Aperçu de la géométrie du site (carte en lecture seule).
          // `onAdjustPressed` null ⇒ pas de bouton, juste la mini-carte
          // avec le Point / LineString / Polygon du site.
          if (_site.geom != null) _buildGeomPreview(),

          // Propriétés du site (champs de base + données spécifiques au module)
          // Affichées dynamiquement via buildPropertiesWidget()
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: buildPropertiesWidget(),
          ),
        ],
      ),
    );
  }

  /// Construit l'aperçu géographique du site à partir de son GeoJSON.
  /// Retourne un SizedBox.shrink() si le geom est illisible.
  Widget _buildGeomPreview() {
    final parsed = GeometryDrawResult.parseGeoJson(_site.geom!);
    if (parsed == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: LocationPreviewHeader(
        geometryType: parsed.geometryType,
        vertices: parsed.coordinates,
        previewCenter: parsed.coordinates.first,
        isLoading: false,
        isAdjusted: false,
        userPosition: _userPosition,
      ),
    );
  }

  Widget _buildVisitsTab() {
    // Configuration de la visite pour la création d'une nouvelle visite
    final visitConfig =
        widget.moduleInfo?.module.complement?.configuration?.visit;

    // Préparer les arguments pour la requête des visites
    final params = (_site.idBaseSite, widget.moduleInfo?.module.id ?? 0);

    // Récupérer toutes les visites de ce site via le provider
    final visitsAsyncValue =
        widget.ref.watch(siteVisitsViewModelProvider(params));

    // Bouton d'ajout de visite
    Widget? addVisitButton = visitConfig != null &&
            canCreateIn(widget.ref, widget.moduleInfo?.module.id,
                PermissionObject.visit)
        ? ElevatedButton.icon(
            key: const Key('create-visit-button'),
            onPressed: () {
              _showAddVisitForm(visitConfig);
            },
            icon: const Icon(Icons.add),
            label: const Text('Nouvelle visite'),
          )
        : null;

    return visitsAsyncValue.when(
      data: (visits) {
        // Filtrer les visites
        if (_visitsFiltered.isEmpty ||
            _visitsFiltered.length != visits.length) {
          _filterVisits(visitsAsyncValue);
        }

        // Utiliser la méthode factorisée pour déterminer les colonnes
        List<String> standardColumns = [
          'actions',
          'visit_date_min',
          'comments'
        ];

        // Ajouter les observateurs si disponibles
        if (_visitsFiltered.isNotEmpty &&
            _visitsFiltered.first.observers != null) {
          standardColumns.add('observers');
        }

        // Utiliser la méthode commune pour déterminer les colonnes
        Map<String, dynamic>? firstItemData =
            _visitsFiltered.isNotEmpty && _visitsFiltered.first.data != null
                ? _visitsFiltered.first.data
                : null;

        List<String> displayColumns = determineDataColumns(
          standardColumns: standardColumns,
          itemConfig: visitConfig,
          firstItemData: firstItemData,
          filterMetaColumns: true,
        );

        // Construire les colonnes du tableau
        List<DataColumn> columns =
            _buildVisitDataColumns(displayColumns, visitConfig);

        // Construire les lignes du tableau
        List<DataRow> rows = _visitsFiltered.map((visit) {
          return _buildVisitDataRow(
            visit,
            displayColumns,
            visitConfig,
          );
        }).toList();

        // Message vide personnalisé
        Widget emptyMessage = Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.calendar_today, size: 48, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              _searchQuery.isNotEmpty
                  ? 'Aucune visite ne correspond à votre recherche'
                  : 'Aucune visite pour ce site',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
          ],
        );

        // Utiliser la méthode factoriée pour construire le tableau
        return buildDataTable(
          columns: columns,
          rows: rows,
          showSearch: true,
          searchHint: 'Rechercher une visite',
          searchController: _searchController,
          onSearchChanged: (value) {
            setState(() {
              _searchQuery = value;
              _filterVisits(visitsAsyncValue);
            });
          },
          headerActions: addVisitButton,
          emptyMessage: emptyMessage,
          isLoading: false,
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => Center(
        child: Text(
          'Erreur lors du chargement des visites: $error',
          style: const TextStyle(color: Colors.red),
        ),
      ),
    );
  }

  List<DataColumn> _buildVisitDataColumns(
      List<String> columns, ObjectConfig? visitConfig) {
    // Utiliser la méthode factorisée pour construire les colonnes du tableau
    return buildDataColumns(
      columns: columns,
      itemConfig: visitConfig,
      predefinedLabels: {
        'actions': 'Actions',
        'visit_date_min': 'Date de visite',
        'comments': 'Commentaires',
        'observers': 'Observateurs',
        'nb_observations': 'Nb. observations',
      },
    );
  }

  DataRow _buildVisitDataRow(
    dynamic visit,
    List<String> columns,
    ObjectConfig? visitConfig,
  ) {
    // Générer le schéma unifié pour la visite
    Map<String, dynamic> schema = {};
    if (visitConfig != null) {
      schema =
          FormConfigParser.generateUnifiedSchema(visitConfig, customConfig);
    }

    return DataRow(
      cells: columns.map((column) {
        // Cellule d'actions
        if (column == 'actions') {
          return DataCell(
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.visibility, size: 20),
                  tooltip: 'Voir les détails',
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => VisitDetailPage(
                          visit: visit,
                          site: _site,
                          moduleInfo: widget.moduleInfo,
                          fromSiteGroup: widget.fromSiteGroup,
                        ),
                      ),
                    );
                    // L'utilisateur a pu ajouter/supprimer des observations
                    // sur cette visite : on rafraîchit la map
                    // _observationCountByVisitId pour que la colonne
                    // "Nb. observations" du tableau soit à jour.
                    if (mounted) _loadVisitStats();
                  },
                  constraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 40,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit, size: 20),
                  tooltip: 'Modifier',
                  onPressed: () {
                    if (visitConfig != null) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => VisitFormPage(
                            site: _site,
                            visitConfig: visitConfig,
                            customConfig: customConfig,
                            moduleId: widget.moduleInfo?.module.id,
                            visit: visit,
                            moduleInfo: widget.moduleInfo,
                            siteGroup: widget.fromSiteGroup,
                          ),
                        ),
                      ).then((_) {
                        // Rafraîchir les visites
                        final params = (
                          _site.idBaseSite,
                          widget.moduleInfo?.module.id ?? 0
                        );
                        widget.ref
                            .invalidate(siteVisitsViewModelProvider(params));
                        // Rafraîchir aussi nb_visits / last_visit affichés
                        // dans les propriétés du site.
                        if (mounted) _loadVisitStats();
                      });
                    }
                  },
                  constraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 40,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                  tooltip: 'Supprimer',
                  onPressed: () => _showDeleteVisitConfirmationDialog(visit),
                  constraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 40,
                  ),
                ),
              ],
            ),
          );
        }

        // Colonnes standards
        if (column == 'visit_date_min') {
          return DataCell(Text(formatDateString(visit.visitDateMin)));
        } else if (column == 'comments') {
          final comments = visit.comments ?? '';
          return DataCell(
            Tooltip(
              message: comments.length > 40 ? comments : '',
              child: Text(
                comments,
                overflow: TextOverflow.ellipsis,
                maxLines: 2,
              ),
            ),
          );
        } else if (column == 'observers') {
          // Afficher les observateurs (s'ils existent)
          final ids = (visit.observers as List?)?.whereType<int>().toList() ??
              const <int>[];
          if (ids.isEmpty) return const DataCell(Text(''));
          _requestObserverNames(ids);
          return DataCell(
            Text(
              observerNamesLabel(ids, _observerNamesById),
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
            ),
          );
        } else if (column == 'nb_observations') {
          // Calculé localement depuis t_observations (la valeur n'est pas
          // dans `visit.data`). Affiche 0 si la map n'a pas encore été
          // chargée ou si la visite n'a aucune observation.
          final count = _observationCountByVisitId[visit.idBaseVisit] ?? 0;
          return DataCell(Text('$count'));
        }

        // Données spécifiques (depuis le champ data)
        if (visit.data != null) {
          dynamic rawValue;

          // Récupérer la valeur brute
          if (visit.data.containsKey(column)) {
            rawValue = visit.data[column];
          }

          if (rawValue != null) {
            // Utiliser la méthode factorisée pour formater la valeur
            String displayValue = formatDataCellValue(
              rawValue: rawValue,
              columnName: column,
              schema: schema,
            );

            // Utiliser la méthode factorisée pour construire la cellule
            return buildFormattedDataCell(
              value: displayValue,
              enableTooltip: true,
              tooltipThreshold: 30,
              maxLines: 1,
            );
          }
        }

        // Valeur vide si aucune donnée
        return buildFormattedDataCell(value: '');
      }).toList(),
    );
  }

  void _filterVisits(AsyncValue<List<dynamic>> visitsAsyncValue) {
    // Utiliser une variable temporaire pour éviter des mises à jour d'état excessives
    List<dynamic> newFilteredVisits = [];

    if (visitsAsyncValue is AsyncData) {
      final visits = visitsAsyncValue.value ?? [];

      if (_searchQuery.isEmpty) {
        newFilteredVisits = List.from(visits);
      } else {
        final query = _searchQuery.toLowerCase();
        newFilteredVisits = visits.where((visit) {
          // Recherche par date de visite
          final date = visit.visitDateMin?.toLowerCase() ?? '';
          // Recherche par commentaires
          final comments = visit.comments?.toLowerCase() ?? '';
          return date.contains(query) || comments.contains(query);
        }).toList();
      }
    }

    // Mettre à jour l'état uniquement si les résultats ont réellement changé
    // pour éviter des mises à jour d'état infinies
    if (!_areListsEqual(_visitsFiltered, newFilteredVisits)) {
      setState(() {
        _visitsFiltered = newFilteredVisits;
      });
    }
  }

  // Utilitaire pour comparer deux listes
  bool _areListsEqual(List<dynamic> list1, List<dynamic> list2) {
    if (list1.length != list2.length) return false;

    // Pour simplifier, on compare juste les identifiants
    // Pour une comparaison plus précise, on pourrait comparer plus de propriétés
    for (int i = 0; i < list1.length; i++) {
      if (list1[i].idBaseVisit != list2[i].idBaseVisit) {
        return false;
      }
    }

    return true;
  }

  void _showAddVisitForm(ObjectConfig visitConfig) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VisitFormPage(
          site: _site,
          visitConfig: visitConfig,
          customConfig: customConfig,
          moduleId: widget.moduleInfo?.module.id,
          moduleInfo: widget.moduleInfo,
          siteGroup: widget.fromSiteGroup,
        ),
      ),
    ).then((_) {
      // Rafraîchir les visites en utilisant le provider
      final params =
          (_site.idBaseSite, widget.moduleInfo?.module.id ?? 0);
      widget.ref.invalidate(siteVisitsViewModelProvider(params));
      // Rafraîchir aussi nb_visits / last_visit affichés dans les propriétés.
      if (mounted) _loadVisitStats();
    });
  }

  /// Affiche le dialogue de confirmation pour la suppression d'une visite depuis la liste
  void _showDeleteVisitConfirmationDialog(BaseVisit visit) async {
    final siteVisitsViewModel = widget.ref.read(siteVisitsViewModelProvider(
        (_site.idBaseSite, widget.moduleInfo?.module.id ?? 0)).notifier);

    // Compter les observations de cette visite
    final observationCount = await siteVisitsViewModel
        .getObservationCountForVisit(visit.idBaseVisit);

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer la visite'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                'Voulez-vous vraiment supprimer la visite du ${formatDateString(visit.visitDateMin)} ?'),
            if (observationCount > 0) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning, color: Colors.orange),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        observationCount == 1
                            ? 'Cette action supprimera également 1 observation et tous ses détails associés.'
                            : 'Cette action supprimera également $observationCount observations et tous leurs détails associés.',
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _deleteVisitFromList(visit);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  /// Supprime une visite depuis la liste
  void _deleteVisitFromList(BaseVisit visit) async {
    final siteVisitsViewModel = widget.ref.read(siteVisitsViewModelProvider(
        (_site.idBaseSite, widget.moduleInfo?.module.id ?? 0)).notifier);

    try {
      final success = await siteVisitsViewModel.deleteVisit(visit.idBaseVisit);

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Visite supprimée avec succès'),
            backgroundColor: Colors.green,
          ),
        );

        // Pas besoin de navigation car on reste sur la même page
        // Le ViewModel va automatiquement rafraîchir la liste
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Erreur lors de la suppression de la visite'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

/// Libellé de la colonne « Observateurs » : les noms connus, dans l'ordre de
/// la visite ; un observateur absent des listes téléchargées reste visible
/// sous la forme « Observateur #id » (#258).
@visibleForTesting
String observerNamesLabel(List<int> ids, Map<int, String> namesById) => ids
    .map((id) => namesById[id] ?? 'Observateur #$id')
    .join(', ');
