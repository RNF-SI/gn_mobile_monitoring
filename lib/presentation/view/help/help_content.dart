import 'package:flutter/material.dart';

/// Une rubrique de l'aide. Les paragraphes qui commencent par « • » sont
/// affichés en liste à puces, ceux qui commencent par un chiffre suivi
/// d'un point en étapes.
class HelpSection {
  final String id;
  final String title;
  final IconData icon;
  final List<String> paragraphs;

  const HelpSection({
    required this.id,
    required this.title,
    required this.icon,
    required this.paragraphs,
  });
}

/// Identifiants des rubriques, pour y renvoyer depuis un écran de l'app.
abstract class HelpTopics {
  static const principle = 'principe';
  static const observers = 'observateurs';
  static const rights = 'droits';
  static const upload = 'televersement';
  static const duplicates = 'doublons';
  static const update = 'mise-a-jour';
  static const problem = 'probleme';
}

/// Contenu de l'aide, écrit pour les personnes qui saisissent sur le
/// terrain. Les libellés cités (« Téléversement », « Observateurs par
/// défaut »…) sont ceux du menu et des écrans : à garder en phase.
const helpSections = <HelpSection>[
  HelpSection(
    id: HelpTopics.principle,
    title: 'Saisir sur le terrain, envoyer au retour',
    icon: Icons.route_outlined,
    paragraphs: [
      'Une fois le protocole téléchargé, l\'application fonctionne sans '
          'réseau.',
      '1. Avec du réseau, téléchargez le module (bouton « Télécharger »). '
          'Pour un gros protocole (des milliers de sites), comptez une à '
          'deux minutes : le bouton du module affiche l\'avancement en '
          'pourcentage.',
      '2. Sur le terrain, saisissez sites, visites et observations, même sans '
          'réseau. Tout reste enregistré sur le téléphone.',
      '3. Au retour du réseau, menu ☰ → « Téléversement » envoie vos saisies '
          'dans GeoNature.',
      'Menu ☰ → « Mettre à jour les données » récupère ce qui a changé sur le '
          'serveur : sites, listes d\'observateurs, vos droits.',
    ],
  ),
  HelpSection(
    id: HelpTopics.observers,
    title: 'Observateurs',
    icon: Icons.group_outlined,
    paragraphs: [
      'Vous êtes coché d\'office comme observateur d\'une nouvelle visite. '
          'Touchez « Ajouter / retirer » pour ajouter les personnes qui vous '
          'accompagnent, ou pour vous retirer si vous saisissez pour '
          'quelqu\'un d\'autre.',
      'Les personnes proposées sont celles de la liste d\'observateurs du '
          'protocole, la même que sur le site web. Un nom manque ? Faites '
          '« Mettre à jour les données » ; s\'il manque toujours, demandez à '
          'l\'administrateur GeoNature de l\'ajouter à la liste.',
      'Un numéro s\'affiche à la place d\'un nom (Observateur #12) ? La '
          'liste d\'observateurs n\'est pas encore sur le téléphone, par '
          'exemple juste après une mise à jour de l\'application : faites '
          '« Mettre à jour les données ».',
      'Observateurs par défaut : menu ☰ → « Observateurs par défaut ». Cochez '
          'une fois les collègues avec qui vous partez sur le terrain : ils '
          'seront cochés avec vous dans chaque nouvelle saisie, si la liste '
          'du protocole les propose. Ce réglage s\'efface à la déconnexion.',
      '• L\'observateur principal d\'un site ou d\'une aire est prérempli avec '
          'votre nom.',
      '• Le déterminateur, le descripteur et les champs du même genre sont à '
          'choisir vous-même.',
      '• Avec « Enchaîner les saisies », certains protocoles gardent les '
          'observateurs d\'une saisie à la suivante.',
    ],
  ),
  HelpSection(
    id: HelpTopics.rights,
    title: 'Pourquoi je ne peux pas créer…',
    icon: Icons.lock_outline,
    paragraphs: [
      'L\'application applique vos droits GeoNature, comme le site web : un '
          'bouton de création (aire, site, visite, observation) n\'apparaît '
          'que si vous avez le droit de créer cet objet dans ce module.',
      'Les jeux de données proposés pour une visite sont ceux où vous avez le '
          'droit de saisir. Si l\'application affiche « Aucun jeu de données ne '
          'vous est ouvert en saisie », demandez ce droit à l\'administrateur '
          'GeoNature.',
      'Après un changement de vos droits, faites menu ☰ → « Mettre à jour les '
          'données » pour que l\'application en tienne compte.',
      'Sur le téléphone, vous pouvez modifier ou supprimer ce que vous avez '
          'saisi tant que ce n\'est pas envoyé. Ensuite, les modifications se '
          'font sur le site web.',
    ],
  ),
  HelpSection(
    id: HelpTopics.upload,
    title: 'Téléversement interrompu',
    icon: Icons.cloud_off_outlined,
    paragraphs: [
      'Si le réseau coupe ou si le serveur ne répond plus pendant l\'envoi, '
          'rien n\'est perdu.',
      'Le bilan donne deux chiffres pour chaque type de saisie : « Envoyés à '
          'GeoNature » et « Restent sur ce téléphone ».',
      'Relancez le téléversement quand le réseau revient : seul ce qui reste '
          'est envoyé.',
      '• Une visite reste sur le téléphone tant que toutes ses observations ne '
          'sont pas parties.',
      '• Un site créé dans une nouvelle aire attend que l\'aire soit envoyée.',
      '• Les visites et observations envoyées quittent le téléphone : vous les '
          'retrouvez dans GeoNature.',
    ],
  ),
  HelpSection(
    id: HelpTopics.duplicates,
    title: 'Relancer sans créer de doublon',
    icon: Icons.content_copy_outlined,
    paragraphs: [
      'Il arrive que le serveur enregistre une saisie mais que sa réponse se '
          'perde : coupure, appel reçu, réseau faible. L\'application ne sait '
          'pas alors si l\'envoi a réussi.',
      'Chaque saisie porte un identifiant unique, créé sur le téléphone. À la '
          'reprise, l\'application demande d\'abord au serveur s\'il l\'a déjà '
          'reçue : si oui, elle ne la renvoie pas.',
      'Vous pouvez donc relancer le téléversement sans craindre de doublon.',
    ],
  ),
  HelpSection(
    id: HelpTopics.update,
    title: 'Mettre à jour avec des saisies en attente',
    icon: Icons.sync_outlined,
    paragraphs: [
      'Vous pouvez faire « Mettre à jour les données » alors que des saisies '
          'attendent d\'être envoyées.',
      '• Les aires et les sites créés sur le téléphone restent, avec leurs '
          'visites, tant qu\'ils ne sont pas envoyés.',
      '• Une fois envoyés, la mise à jour les reconnaît : ils ne s\'affichent '
          'qu\'une fois, sans conflit.',
      '• Les sites qu\'un collègue a créés sur le web entre-temps s\'ajoutent '
          'sans écraser les vôtres.',
    ],
  ),
  HelpSection(
    id: HelpTopics.problem,
    title: 'En cas de problème',
    icon: Icons.support_agent_outlined,
    paragraphs: [
      'Menu ☰ → « Export des logs » : envoyez le fichier à votre '
          'administrateur, avec ce que vous faisiez au moment du problème.',
      'Menu ☰ → « Informations de connexion » : vérifiez le serveur et le '
          'compte utilisés.',
    ],
  ),
];
