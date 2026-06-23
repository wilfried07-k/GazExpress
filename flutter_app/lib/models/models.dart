// lib/models/models.dart
// Tous les modèles de données de l'application GazExpress

// ═══════════════════════════════════════════════════════
// UserModel
// ═══════════════════════════════════════════════════════
class UserModel {
  final String id;
  final String nom;
  final String telephone;
  final String email;
  final List<Address> adresses;
  final NotificationPreferences notifications;
  final List<PaymentMethod> paymentMethods;
  final String? fcmToken;

  UserModel({
    required this.id,
    required this.nom,
    required this.telephone,
    required this.email,
    required this.adresses,
    required this.notifications,
    required this.paymentMethods,
    this.fcmToken,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
        nom: json['nom'] ?? '',
        telephone: json['telephone'] ?? '',
        email: json['email'] ?? '',
        adresses: (json['adresses'] as List? ?? [])
            .map((a) => Address.fromJson(a))
            .toList(),
        notifications: NotificationPreferences.fromJson(json['notifications'] ?? {}),
        paymentMethods: (json['paymentMethods'] as List? ?? [])
          .map((p) => PaymentMethod.fromJson(p))
          .toList(),
        fcmToken: json['fcmToken'],
      );

  Map<String, dynamic> toJson() => {
        '_id': id,
        'nom': nom,
        'telephone': telephone,
        'email': email,
        'adresses': adresses.map((a) => a.toJson()).toList(),
        'notifications': notifications.toJson(),
        'paymentMethods': paymentMethods.map((p) => p.toJson()).toList(),
      };

  UserModel copyWith({
    String? id,
    String? nom,
    String? telephone,
    String? email,
    List<Address>? adresses,
    NotificationPreferences? notifications,
    List<PaymentMethod>? paymentMethods,
    String? fcmToken,
  }) {
    return UserModel(
      id: id ?? this.id,
      nom: nom ?? this.nom,
      telephone: telephone ?? this.telephone,
      email: email ?? this.email,
      adresses: adresses ?? this.adresses,
      notifications: notifications ?? this.notifications,
      paymentMethods: paymentMethods ?? this.paymentMethods,
      fcmToken: fcmToken ?? this.fcmToken,
    );
  }
}

// ═══════════════════════════════════════════════════════
// Address
// ═══════════════════════════════════════════════════════
class Address {
  final String id;
  final String libelle;
  final String adresse;
  final double latitude;
  final double longitude;

  Address({
    required this.id,
    required this.libelle,
    required this.adresse,
    required this.latitude,
    required this.longitude,
  });

  factory Address.fromJson(Map<String, dynamic> json) => Address(
        id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
        libelle: json['libelle'] ?? '',
        adresse: json['adresse'] ?? '',
        latitude: (json['coordonnees']?['lat'] ?? 3.866).toDouble(),
        longitude: (json['coordonnees']?['lng'] ?? 11.517).toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'libelle': libelle,
        'adresse': adresse,
        'coordonnees': {'lat': latitude, 'lng': longitude},
      };
}
 
// ═══════════════════════════════════════════════════════
// NotificationPreferences
// ═══════════════════════════════════════════════════════
class NotificationPreferences {
  final bool push;
  final bool sms;
  final bool email;

  NotificationPreferences({
    required this.push,
    required this.sms,
    required this.email,
  });

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) =>
      NotificationPreferences(
        push: json['push'] ?? false,
        sms: json['sms'] ?? false,
        email: json['email'] ?? false,
      );

  Map<String, dynamic> toJson() => {
        'push': push,
        'sms': sms,
        'email': email,
      };
}

// ═══════════════════════════════════════════════════════
// PaymentMethod
// ═══════════════════════════════════════════════════════
class PaymentMethod {
  final String id;
  final String provider;
  final String label;
  final String details;
  final bool primary;

  PaymentMethod({
    required this.id,
    required this.provider,
    required this.label,
    required this.details,
    required this.primary,
  });

  factory PaymentMethod.fromJson(Map<String, dynamic> json) => PaymentMethod(
        id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
        provider: json['provider'] ?? 'unknown',
        label: json['label'] ?? '',
      details: json['details']?.toString() ?? '',
      primary: json['primary'] ?? json['isPrimary'] ?? false,
      );

  Map<String, dynamic> toJson() => {
        'provider': provider,
        'label': label,
      'details': details,
      'isPrimary': primary,
      };
}

// ═══════════════════════════════════════════════════════
// ProductModel
// ═══════════════════════════════════════════════════════
class ProductModel {
  final String id;
  final String nom;
  final double poids;
  final double prix;
  final String marque;
  final String imageUrl;
  final bool disponible;
  final String? description;

  ProductModel({
    required this.id,
    required this.nom,
    required this.poids,
    required this.prix,
    required this.marque,
    required this.imageUrl,
    required this.disponible,
    this.description,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final rawImageUrl = json['imageUrl'];
    return ProductModel(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      nom: json['nom'] ?? '',
      poids: (json['poids'] ?? 0).toDouble(),
      prix: (json['prix'] ?? 0).toDouble(),
      marque: json['marque'] ?? '',
      imageUrl: rawImageUrl != null ? rawImageUrl.toString().trim() : '',
      disponible: json['disponible'] ?? true,
      description: json['description'],
    );
  }
}

// ═══════════════════════════════════════════════════════
// LivreurModel
// ═══════════════════════════════════════════════════════
class LivreurModel {
  final String id;
  final String nom;
  final String telephone;
  final double note;
  final String vehicule;
  final double latitude;
  final double longitude;
  final double distanceKm;
  final int etaMinutes;

  LivreurModel({
    required this.id,
    required this.nom,
    required this.telephone,
    required this.note,
    required this.vehicule,
    required this.latitude,
    required this.longitude,
    required this.distanceKm,
    required this.etaMinutes,
  });

  factory LivreurModel.fromJson(Map<String, dynamic> json) => LivreurModel(
        id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
        nom: json['nom'] ?? '',
        telephone: json['telephone'] ?? '',
        note: (json['note'] ?? 5.0).toDouble(),
        vehicule: json['vehicule'] ?? 'Moto',
        latitude:
            (json['position']?['coordinates']?[1] ?? 3.866).toDouble(),
        longitude:
            (json['position']?['coordinates']?[0] ?? 11.517).toDouble(),
        distanceKm: (json['distanceKm'] ?? 0).toDouble(),
        etaMinutes: (json['etaMinutes'] ?? 0).toInt(),
      );
}

// ═══════════════════════════════════════════════════════
// OrderModel
// ═══════════════════════════════════════════════════════
class OrderModel {
  final String id;
  final String statut;
  final String statutPaiement;
  final ProductModel produit;
  final int quantite;
  final double montantTotal;
  final Address adresseLivraison;
  final String modePaiement;
  final LivreurModel? livreur;
  final DateTime createdAt;
  final DateTime? livraisonEstimee;
  final List<OrderHistorique> historique;

  OrderModel({
    required this.id,
    required this.statut,
    required this.statutPaiement,
    required this.produit,
    required this.quantite,
    required this.montantTotal,
    required this.adresseLivraison,
    required this.modePaiement,
    this.livreur,
    required this.createdAt,
    this.livraisonEstimee,
    required this.historique,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) => OrderModel(
        id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
        statut: json['statut'] ?? 'en_attente',
        statutPaiement: json['statutPaiement'] ?? 'en_attente',
        produit: ProductModel.fromJson(json['produit'] ?? {}),
        quantite: (json['quantite'] ?? 1).toInt(),
        montantTotal: (json['montantTotal'] ?? 0).toDouble(),
        adresseLivraison: Address.fromJson(json['adresseLivraison'] ?? {}),
        modePaiement: json['modePaiement'] ?? 'cash',
        livreur: json['livreur'] is Map<String, dynamic>
            ? LivreurModel.fromJson(json['livreur'])
            : null,
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'])
            : DateTime.now(),
        livraisonEstimee: json['livraisonEstimee'] != null
            ? DateTime.parse(json['livraisonEstimee'])
            : null,
        historique: (json['historique'] as List? ?? [])
            .map((h) => OrderHistorique.fromJson(h))
            .toList(),
      );

  /// Retourne true si la commande est encore en cours
  bool get enCours => [
        'en_attente',
        'confirme',
        'assigne',
        'en_route',
      ].contains(statut);

  /// Label lisible du statut
  String get statutLabel {
    switch (statut) {
      case 'en_attente': return 'En attente';
      case 'confirme':   return 'Confirmé';
      case 'assigne':    return 'Livreur assigné';
      case 'en_route':   return 'En route';
      case 'livre':      return 'Livré';
      case 'annule':     return 'Annulé';
      default:           return statut;
    }
  }
}

// ═══════════════════════════════════════════════════════
// OrderHistorique
// ═══════════════════════════════════════════════════════
class OrderHistorique {
  final String statut;
  final String message;
  final DateTime date;

  OrderHistorique({
    required this.statut,
    required this.message,
    required this.date,
  });

  factory OrderHistorique.fromJson(Map<String, dynamic> json) =>
      OrderHistorique(
        statut: json['statut'] ?? '',
        message: json['message'] ?? '',
        date: json['date'] != null
            ? DateTime.parse(json['date'])
            : DateTime.now(),
      );
}

// ═══════════════════════════════════════════════════════
// MessageModel
// ═══════════════════════════════════════════════════════
class MessageModel {
  final String id;
  final String commandeId;
  final String senderId;
  final String senderRole;
  final String text;
  final bool read;
  final DateTime createdAt;

  MessageModel({
    required this.id,
    required this.commandeId,
    required this.senderId,
    required this.senderRole,
    required this.text,
    required this.read,
    required this.createdAt,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) => MessageModel(
        id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
        commandeId: json['commande']?.toString() ?? '',
        senderId: json['sender']?.toString() ?? '',
        senderRole: json['senderRole'] ?? 'client',
        text: json['text'] ?? '',
        read: json['read'] ?? false,
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'])
            : DateTime.now(),
      );
}

// ═══════════════════════════════════════════════════════
// StationModel
// ═══════════════════════════════════════════════════════
class StationModel {
  final String id;
  final String nom;
  final String adresse;
  final String ville;
  final double? latitude;
  final double? longitude;
  final bool estime;
  final String imageUrl;
  final String linkUrl;

  StationModel({
    required this.id,
    required this.nom,
    required this.adresse,
    required this.ville,
    this.latitude,
    this.longitude,
    this.estime = true,
    this.imageUrl = '',
    this.linkUrl = '',
  });

  factory StationModel.fromJson(Map<String, dynamic> json) => StationModel(
        id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
        nom: json['nom'] ?? '',
        adresse: json['adresse'] ?? '',
        ville: json['ville'] ?? '',
        latitude: json['coordonnees']?['lat'] != null ? (json['coordonnees']['lat'] as num).toDouble() : null,
        longitude: json['coordonnees']?['lng'] != null ? (json['coordonnees']['lng'] as num).toDouble() : null,
        estime: json['estime'] ?? true,
        imageUrl: (json['imageUrl'] ?? '').toString(),
        linkUrl: (json['linkUrl'] ?? '').toString(),
      );
}
