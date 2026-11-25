# TP2 — Personnalisation et automatisation des VM avec Cloud-Init

## 1. Présentation

- **Formation :** Master Big Data et Cloud Computing (BD2C)
- **Établissement :** Faculté des Sciences Aïn Chock — Université Hassan II de Casablanca
- **Module :** Virtualisation et Cloud Computing
- **Année universitaire :** 2026-2027

Ce TP porte sur la personnalisation, la configuration et le déploiement automatisé de machines virtuelles KVM à l'aide de Cloud-Init.

Il s'inscrit dans la continuité du TP1 consacré à KVM, QEMU et libvirt, et prépare l'utilisation d'Ansible dans le TP3.

## 2. Objectifs

- Comprendre l'architecture et les phases d'exécution de Cloud-Init.
- Personnaliser des machines virtuelles avec la datasource NoCloud.
- Automatiser la création des utilisateurs et la configuration SSH.
- Configurer automatiquement les interfaces réseau.
- Installer des paquets et personnaliser les systèmes invités.
- Définir des profils de machines virtuelles en YAML.
- Générer des configurations avec Python et Jinja2.
- Automatiser le déploiement de plusieurs machines virtuelles.
- Diagnostiquer et corriger les erreurs Cloud-Init.
- Mettre en place une infrastructure reproductible.

## 3. Environnement technique

| Composant | Technologie |
|---|---|
| Système physique | Windows 10 Pro |
| Hyperviseur principal | VMware Workstation |
| Hôte de virtualisation | Ubuntu Desktop 24.04 LTS |
| Virtualisation imbriquée | KVM / QEMU |
| Gestion des VM | libvirt, virsh, virt-install |
| Système invité | Ubuntu Server 24.04 LTS |
| Initialisation | Cloud-Init / NoCloud |
| Format des disques | QCOW2 |
| Langage de configuration | YAML |
| Moteur de templates | Jinja2 |
| Automatisation | Python et Bash |
| Authentification | SSH ED25519 |
| Réseau | NAT libvirt / DHCP |
| Gestion de versions | Git et GitHub |

## 4. Architecture fonctionnelle

```mermaid
flowchart TD
    A[Inventaire YAML] --> C[Generateur Python]
    B[Profils YAML] --> C
    T[Templates Jinja2] --> C

    C --> D[user-data]
    C --> E[meta-data]
    C --> F[network-config]

    D --> G[deploy.sh]
    E --> G
    F --> G

    G --> H[ISO NoCloud]
    G --> J[Disque QCOW2 independant]
    I[Image QCOW2 de reference] --> J

    H --> K[virt-install]
    J --> K

    K --> L[Machine virtuelle KVM]
    L --> M[Initialisation Cloud-Init]
    M --> N[Validation SSH et services]
```

L'inventaire YAML définit les caractéristiques logiques des machines virtuelles, notamment leur nom, leur hostname, leur utilisateur, leur interface réseau et leur profil.

Les profils YAML définissent les rôles et les logiciels associés à chaque machine.

Le générateur Python exploite les templates Jinja2 pour produire les configurations Cloud-Init.

Le script Bash automatise ensuite la création du support NoCloud, la préparation du disque et le déploiement de la machine virtuelle avec KVM/libvirt.

## 5. Arborescence du projet

```text
tp2-Cloud-init/
├── README.md
├── captures/
└── source/
    ├── .gitignore
    ├── .gitattributes
    ├── requirements.txt
    ├── generate.py
    ├── deploy.sh
    │
    ├── inventory/
    │   └── vms.yml
    │
    ├── profiles/
    │   ├── web.yml
    │   ├── db.yml
    │   └── admin.yml
    │
    ├── templates/
    │   ├── user-data.j2
    │   └── network-config.j2
    │
    ├── nocloud/
    │   ├── user-data
    │   ├── meta-data
    │   ├── ssh/
    │   ├── reseau/
    │   ├── nginx/
    │   ├── diagnostic/
    │   └── diagnostic-corrige/
    │
    └── generated/
        ├── bd2c-web/
        │   ├── user-data
        │   ├── meta-data
        │   └── network-config
        │
        ├── bd2c-db/
        │   ├── user-data
        │   ├── meta-data
        │   └── network-config
        │
        ├── bd2c-admin/
        │   ├── user-data
        │   ├── meta-data
        │   └── network-config
        │
        └── bd2c-test-deploy/
            ├── user-data
            ├── meta-data
            └── network-config
```

### Rôle des principaux composants

| Composant | Description |
|---|---|
| `captures/` | Captures d'écran et preuves des manipulations |
| `nocloud/` | Configurations Cloud-Init des différents exercices |
| `profiles/` | Définition des rôles et logiciels |
| `inventory/` | Inventaire des machines virtuelles |
| `templates/` | Templates Jinja2 |
| `generated/` | Configurations générées automatiquement |
| `generate.py` | Générateur Python des configurations |
| `deploy.sh` | Script de déploiement automatique |
| `requirements.txt` | Dépendances Python |
| `.gitignore` | Exclusion des fichiers sensibles et volumineux |
| `.gitattributes` | Gestion des fins de lignes Windows/Linux |

## 6. Prérequis

Disposer d'un environnement KVM/libvirt opérationnel et d'une image QCOW2 généralisée issue du TP1.

Toutes les commandes de génération et de déploiement sont exécutées sur l'hôte Ubuntu.

### Installation des outils

```bash
sudo apt update

sudo apt install -y \
    qemu-kvm \
    libvirt-daemon-system \
    libvirt-clients \
    virtinst \
    genisoimage \
    python3-venv \
    openssh-client
```

### Vérification de l'environnement

```bash
sudo virsh list --all

sudo virsh net-info default
```

### Image de référence

L'image de référence utilisée dans ce TP est :

```text
/var/lib/libvirt/images/ubuntu-template-v1.qcow2
```

Cette image a été préparée lors du TP1.

Elle doit notamment disposer de :

- Ubuntu Server 24.04 LTS.
- Cloud-Init.
- OpenSSH Server.
- QEMU Guest Agent, utilisé dans notre environnement.

L'image QCOW2 n'est pas publiée dans le dépôt GitHub en raison de sa taille.

Chaque machine virtuelle est créée à partir d'une copie indépendante de cette image.

## 7. Configuration Cloud-Init et NoCloud

Cloud-Init permet d'initialiser automatiquement une machine virtuelle lors de son premier démarrage.

La datasource NoCloud permet de fournir localement les données nécessaires à cette initialisation.

### Fichiers de configuration

| Fichier | Fonction |
|---|---|
| `user-data` | Configuration du système, des utilisateurs, des clés SSH et des logiciels |
| `meta-data` | Identification de l'instance et hostname |
| `network-config` | Configuration des interfaces réseau |

### Création d'une ISO NoCloud

Depuis le dossier `source/` :

```bash
cd nocloud

genisoimage -output seed.iso \
    -volid cidata \
    -joliet \
    -rock \
    user-data meta-data

cd ..
```

Lorsque la configuration réseau est fournie, le fichier `network-config` doit également être intégré à l'ISO.

Le label `cidata` permet à Cloud-Init d'identifier le support de configuration NoCloud.

### Configuration réseau

Les machines virtuelles utilisent le réseau NAT par défaut de libvirt.

```yaml
version: 2
ethernets:
  enp1s0:
    dhcp4: true
```

| Paramètre | Valeur |
|---|---|
| Réseau libvirt | default |
| Bridge | virbr0 |
| Sous-réseau | 192.168.122.0/24 |
| Passerelle | 192.168.122.1 |
| Attribution des adresses | DHCP |
| Interface des VM | enp1s0 |

## 8. Profils YAML

Trois profils sont définis dans le dossier `profiles/`.

### Profil Web

Fichier : `profiles/web.yml`

- Installation de Nginx.
- Mise en place d'un serveur Web.

### Profil Database

Fichier : `profiles/db.yml`

- Installation de PostgreSQL.
- Mise en place d'un serveur de base de données.

### Profil Admin

Fichier : `profiles/admin.yml`

- Git.
- curl.
- htop.
- Outils d'administration système.

### Synthèse

| Profil | Logiciels | Fonction |
|---|---|---|
| web | Nginx | Serveur Web |
| db | PostgreSQL | Serveur de base de données |
| admin | Git, curl, htop | Administration système |

Cette séparation permet de réutiliser les mêmes templates pour plusieurs types de machines virtuelles.

## 9. Inventaire des machines virtuelles

Le fichier `inventory/vms.yml` définit les trois machines du mini-projet.

```yaml
vms:
  - name: bd2c-web
    hostname: web01
    username: etudiant
    interface: enp1s0
    profile: web

  - name: bd2c-db
    hostname: db01
    username: etudiant
    interface: enp1s0
    profile: db

  - name: bd2c-admin
    hostname: admin01
    username: etudiant
    interface: enp1s0
    profile: admin
```

### Infrastructure cible

| Nom libvirt | Hostname | Profil | Utilisateur |
|---|---|---|---|
| bd2c-web | web01 | web | etudiant |
| bd2c-db | db01 | db | etudiant |
| bd2c-admin | admin01 | admin | etudiant |

Les paramètres matériels sont actuellement définis dans `deploy.sh`.

| Ressource | Configuration |
|---|---|
| Mémoire RAM | 1536 Mio |
| Processeurs | 2 vCPU |
| Système invité | Ubuntu Server 24.04 LTS |
| Disque | Copie QCOW2 indépendante |
| Réseau | NAT / DHCP |

Cette configuration a été retenue en tenant compte des ressources matérielles disponibles.

## 10. Templates Jinja2

Deux templates sont utilisés pour générer dynamiquement les configurations.

### Template user-data

Fichier : `templates/user-data.j2`

Ce template permet de personnaliser :

- Le hostname.
- L'utilisateur.
- Les groupes et permissions sudo.
- La clé publique SSH.
- Les paquets à installer.

### Template network-config

Fichier : `templates/network-config.j2`

```jinja2
version: 2
ethernets:
  {{ interface }}:
    dhcp4: true
```

L'utilisation de Jinja2 permet de séparer les données de configuration des modèles et d'éviter la duplication des fichiers Cloud-Init.

## 11. Génération automatique des configurations

### Préparation du projet

```bash
cd tp2-Cloud-init/source
```

### Création de l'environnement virtuel Python

```bash
python3 -m venv .venv

source .venv/bin/activate
```

### Installation des dépendances

```bash
python -m pip install -r requirements.txt
```

Les dépendances utilisées sont :

```text
Jinja2==3.1.6
PyYAML==6.0.3
```

### Préparation de la clé SSH

Si aucune paire de clés dédiée au TP n'existe déjà :

```bash
ssh-keygen -t ed25519 -f ~/.ssh/bd2c_tp2
```

La clé publique utilisée par le générateur est :

```text
~/.ssh/bd2c_tp2.pub
```

La clé privée doit rester sur la machine de son propriétaire.

### Exécution du générateur

```bash
python generate.py
```

Le script réalise les opérations suivantes :

1. Lecture de l'inventaire YAML.
2. Lecture du profil associé à chaque machine.
3. Chargement des templates Jinja2.
4. Lecture de la clé publique SSH.
5. Génération du fichier `user-data`.
6. Génération du fichier `meta-data`.
7. Génération du fichier `network-config`.

### Vérification des fichiers générés

```bash
find generated -type f | sort
```

Après un clonage du dépôt, il est nécessaire de régénérer les configurations avec sa propre clé publique SSH avant tout nouveau déploiement.

## 12. Déploiement automatique

Le script `deploy.sh` automatise le déploiement des machines virtuelles.

### Fonctionnalités du script

- Validation du nom de la machine virtuelle.
- Vérification de l'absence d'une VM portant le même nom.
- Protection des fichiers disque et ISO de destination existants.
- Vérification de l'image QCOW2 de référence.
- Vérification des fichiers Cloud-Init.
- Création automatique de l'ISO NoCloud.
- Copie indépendante du disque QCOW2.
- Création et démarrage de la VM avec `virt-install`.

### Vérification du script

```bash
chmod +x deploy.sh

bash -n deploy.sh
```

### Déploiement du serveur Web

```bash
./deploy.sh bd2c-web
```

### Déploiement du serveur Database

```bash
./deploy.sh bd2c-db
```

### Déploiement du serveur Admin

```bash
./deploy.sh bd2c-admin
```

Compte tenu des ressources matérielles disponibles, les machines virtuelles ont été déployées et testées successivement.

Sur un environnement disposant de peu de mémoire, il est recommandé d'arrêter une machine avant de déployer la suivante.

### Protection contre le redéploiement

Lorsqu'une machine existe déjà, le script refuse son redéploiement.

Exemple :

```text
Erreur : la VM bd2c-web existe deja.
```

Cette protection permet de conserver les machines virtuelles et leurs disques existants.

### Limites actuelles

- Les paramètres CPU, RAM et système d'exploitation sont définis directement dans le script.
- Le script déploie une seule machine par exécution.
- Une ISO intermédiaire située dans `generated/` peut être régénérée.
- Aucun nettoyage automatique n'est réalisé en cas d'échec partiel du déploiement.

## 13. Vérification des machines virtuelles

### Liste des machines virtuelles

```bash
sudo virsh list --all
```

### Récupération des adresses IP

```bash
sudo virsh domifaddr bd2c-web --source lease
```

```bash
sudo virsh net-dhcp-leases default
```

### Connexion SSH

Remplacer `ADRESSE_IP` par l'adresse obtenue.

```bash
ssh -i ~/.ssh/bd2c_tp2 etudiant@ADRESSE_IP
```

### Vérification du système invité

Depuis la machine virtuelle :

```bash
hostnamectl

whoami

ip addr

ip route
```

### Vérification de Cloud-Init

```bash
cloud-init status --wait

cloud-init status --long

cloud-init query instance_id

sudo cloud-init schema --system
```

### Validation du serveur Web

```bash
systemctl status nginx

systemctl is-enabled nginx

curl -I http://localhost
```

### Validation du serveur Database

```bash
systemctl status postgresql

pg_lsclusters

pg_isready
```

### Validation du serveur Admin

```bash
git --version

curl --version

htop --version
```

### Arrêt propre d'une machine virtuelle

Depuis l'hôte Ubuntu :

```bash
sudo virsh shutdown bd2c-web
```

Vérification :

```bash
sudo virsh domstate bd2c-web
```

## 14. Diagnostic et dépannage

Les commandes suivantes permettent d'analyser le fonctionnement de Cloud-Init :

```bash
cloud-init status --long

sudo cloud-init analyze show

sudo tail -n 80 /var/log/cloud-init.log

sudo tail -n 80 /var/log/cloud-init-output.log

sudo cloud-init schema --system
```

### Introduction d'une erreur volontaire

Une erreur a été introduite dans la configuration du module `write_files`.

```yaml
write_files:
  - path: /etc/bd2c-diag.txt
    content:
      message: "Diagnostic Cloud-Init BD2C"
    permissions: '0644'
```

Le champ `content` contenait un dictionnaire YAML au lieu d'une chaîne de caractères.

Cette configuration provoquait une erreur lors de l'exécution du module `write_files`.

### Identification de l'erreur

L'analyse du statut, du schéma et des journaux Cloud-Init a permis d'identifier l'origine du problème.

Le message d'erreur observé était :

```text
AttributeError: 'dict' object has no attribute 'encode'
```

### Correction

```yaml
write_files:
  - path: /etc/bd2c-diag.txt
    content: |
      Diagnostic Cloud-Init BD2C
    permissions: '0644'
```

Une nouvelle machine virtuelle a été déployée avec la configuration corrigée, un disque indépendant et un identifiant d'instance distinct.

### Validation après correction

Les vérifications ont confirmé :

- Une initialisation Cloud-Init sans erreur.
- La validité des schémas Cloud-Init.
- L'exécution correcte du module `write_files`.
- La création du fichier `/etc/bd2c-diag.txt`.
- La présence du contenu attendu.

Les configurations correspondantes sont conservées dans :

```text
source/nocloud/diagnostic/
source/nocloud/diagnostic-corrige/
```

La première configuration contient volontairement une erreur à des fins pédagogiques.

## 15. Résultats obtenus

### Infrastructure finale du mini-projet

| Machine virtuelle | Hostname | Adresse IP observée | Résultat |
|---|---|---|---|
| bd2c-web | web01 | 192.168.122.181 | Nginx opérationnel, HTTP 200 |
| bd2c-db | db01 | 192.168.122.144 | PostgreSQL opérationnel |
| bd2c-admin | admin01 | 192.168.122.114 | Outils d'administration disponibles |

Pour les trois machines, les vérifications ont confirmé :

- Un hostname personnalisé.
- Un identifiant Cloud-Init unique.
- Un disque QCOW2 indépendant.
- Une configuration réseau fonctionnelle.
- Une connexion SSH par clé.
- Une initialisation Cloud-Init sans erreur.
- La disponibilité des logiciels associés au profil.

Les adresses IP sont attribuées dynamiquement par DHCP et peuvent changer.

### Validation du déploiement automatisé

Une machine supplémentaire a été créée pour tester l'ensemble de la chaîne d'automatisation.

| Paramètre | Résultat |
|---|---|
| Nom libvirt | bd2c-test-deploy |
| Hostname | test01 |
| Profil | admin |
| Utilisateur | etudiant |
| Instance-ID | iid-bd2c-test-deploy |
| Adresse IP observée | 192.168.122.235 |
| Datasource | NoCloud |
| Cloud-Init | done |
| Erreurs Cloud-Init | Aucune |
| Connexion SSH | Fonctionnelle |
| Schéma user-data | Valide |
| Schéma network-config | Valide |
| Git | 2.43.0 |
| curl | 8.5.0 |
| htop | 3.3.0 |

Cette machine a été ajoutée temporairement à l'inventaire afin de tester la génération des configurations et le déploiement automatique.

L'inventaire principal a ensuite été restauré pour conserver uniquement les trois machines du mini-projet.

Les configurations générées de cette machine sont conservées comme preuve du test.

Pour reproduire ce test avec une autre clé SSH, il faut ajouter temporairement une entrée correspondante dans l'inventaire et régénérer ses configurations.

## 16. État d'avancement

### Partie I — Initiation et configuration des VM

- [x] Exercice 1 — Découvrir Cloud-Init et son architecture.
- [x] Exercice 2 — Écrire le premier user-data.
- [x] Exercice 3 — Générer une ISO NoCloud.
- [x] Exercice 4 — Déployer une VM personnalisée.
- [x] Exercice 5 — Utilisateurs et authentification SSH par clé.
- [x] Exercice 6 — Configuration automatique du réseau.
- [x] Exercice 7 — Paquets, fichiers et commandes.

### Partie II — Industrialisation et déploiement multi-VM

- [x] Exercice 8 — Définition des profils YAML.
- [x] Exercice 9 — Template Jinja2.
- [x] Exercice 10 — Inventaire YAML et génération multi-VM.
- [x] Exercice 11 — Diagnostic et dépannage Cloud-Init.
- [x] Exercice 12 — Mini-projet web01, db01 et admin01.

### Compléments d'automatisation

- [x] Template Jinja2 pour la configuration réseau.
- [x] Génération automatique du fichier network-config.
- [x] Script Bash de déploiement automatique.
- [x] Protection contre le redéploiement des VM existantes.
- [x] Test réel de la chaîne complète d'automatisation.

## 17. Captures et preuves

Le dossier [`captures/`](captures/) contient les captures d'écran réalisées durant le TP.

Ces captures documentent notamment :

- L'architecture de Cloud-Init.
- La validation des fichiers de configuration.
- La création des ISO NoCloud.
- Le déploiement des machines virtuelles.
- L'authentification SSH par clé.
- La configuration réseau DHCP.
- L'installation et la validation de Nginx.
- La définition des profils YAML.
- Les templates Jinja2.
- La génération des configurations.
- La validation des machines Web, Database et Admin.
- Le diagnostic d'une erreur Cloud-Init.
- La validation après correction.
- Le test du déploiement automatique.

## 18. Sécurité et bonnes pratiques

Les éléments suivants ne doivent pas être publiés dans le dépôt :

- Clés SSH privées.
- Mots de passe et secrets.
- Images disque QCOW2 et VMDK.
- Images ISO générées.
- Environnements virtuels Python.
- Fichiers temporaires.

Le fichier `.gitignore` permet d'exclure plusieurs de ces éléments.

Les fichiers doivent néanmoins être vérifiés avant chaque publication.

Les bonnes pratiques appliquées dans ce TP sont :

- Utilisation de clés SSH ED25519.
- Désactivation de l'authentification SSH par mot de passe dans les configurations automatisées.
- Utilisation d'identifiants Cloud-Init distincts.
- Création de disques QCOW2 indépendants.
- Conservation de l'image de référence.
- Séparation des profils, de l'inventaire et des templates.
- Vérification des configurations et des journaux Cloud-Init.
- Protection contre l'écrasement des machines existantes.
- Déploiement successif des VM en fonction des ressources disponibles.

## 19. Préparation du TP3 — Ansible

Les trois machines web01, db01 et admin01 constituent l'infrastructure de départ pour la suite du module.

Les éléments à conserver sont :

- Les machines virtuelles et leurs disques.
- Les noms des machines virtuelles.
- Les hostnames.
- Les adresses IP actualisées.
- L'utilisateur `etudiant`.
- La paire de clés SSH dédiée au laboratoire.
- Les profils YAML.
- L'inventaire des machines virtuelles.
- L'image QCOW2 de référence.

Cette infrastructure permettra de poursuivre l'automatisation avec Ansible, notamment pour la configuration et l'administration centralisées des machines virtuelles.

## Conclusion

Ce TP a permis de comprendre le fonctionnement de Cloud-Init et de passer progressivement d'une configuration manuelle des machines virtuelles à une approche automatisée et reproductible.

L'utilisation de YAML, Python, Jinja2 et Bash a permis de séparer les paramètres de configuration, les profils, les templates et les opérations de déploiement.

La réalisation du mini-projet ainsi que le test du déploiement automatique ont permis de valider la chaîne complète, depuis la définition de l'inventaire jusqu'à l'initialisation et à la vérification des machines virtuelles KVM.

L'infrastructure obtenue constitue également une base pour les prochains travaux pratiques consacrés à Ansible et à l'automatisation des infrastructures.