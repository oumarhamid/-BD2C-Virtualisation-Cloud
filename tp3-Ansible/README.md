
# TP N°3 — Ansible

## Automatisation et industrialisation des configurations

| Information | Description |
|---|---|
| Master | Big Data & Cloud Computing (BD2C) |
| Module | Virtualisation et Cloud Computing |
| Semestre | S3 |
| Année universitaire | 2026-2027 |
| Établissement | FSAC — Université Hassan II de Casablanca |
| Projet fil rouge | FSACCloud |
| Technologie principale | Ansible |

---

## 1. Présentation

Ce troisième travail pratique porte sur l'automatisation de la
configuration et du déploiement de services informatiques avec Ansible.

Il s'inscrit dans le projet fil rouge FSACCloud, dont l'objectif est
de construire progressivement une infrastructure Cloud automatisée.

Les travaux réalisés dans les TP précédents constituent les fondations
de cette infrastructure :

- TP1 : virtualisation avec KVM et libvirt.
- TP2 : automatisation du provisionnement avec Cloud-Init et Jinja2.
- TP3 : automatisation des configurations avec Ansible.
- TP4 : virtualisation système avec LXC/LXD.
- TP5 : automatisation de l'infrastructure avec Terraform.

Le TP3 permet de passer du provisionnement des machines virtuelles
à leur configuration automatisée et à l'installation de services.

---

## 2. Objectifs pédagogiques

- Comprendre l'architecture agentless d'Ansible.
- Configurer les connexions SSH.
- Construire des inventaires INI et YAML.
- Utiliser les commandes ad hoc.
- Développer des playbooks YAML.
- Manipuler les variables et les facts.
- Utiliser les conditions et les boucles.
- Générer des configurations avec Jinja2.
- Déclencher des handlers.
- Organiser les configurations en rôles réutilisables.
- Déployer Nginx, PostgreSQL et MinIO.
- Protéger les secrets avec Ansible Vault.
- Vérifier l'idempotence des configurations.
- Automatiser les tests de validation des services.

---

## 3. Historique de réalisation

Les exercices 1 à 6 ont initialement été réalisés sur les machines
virtuelles provisionnées dans le cadre du TP2.

À la suite de la perte de l'environnement de virtualisation initial,
une nouvelle infrastructure KVM/libvirt a été reconstruite.

Cette reconstruction a permis de reprendre le TP3 à partir des
fichiers déjà sauvegardés dans Git et de terminer les exercices
7 à 13.

Les anciennes captures sont conservées comme preuves des travaux
initialement réalisés.

Les nouvelles captures et preuves textuelles documentent la
configuration reconstruite et les validations finales.

Les résultats historiques et les résultats de la nouvelle
infrastructure sont distingués dans ce document.

---

## 4. Architecture de l'infrastructure

### 4.1. Contrôleur Ansible

| Composant | Configuration |
|---|---|
| Système | Ubuntu 24.04.5 LTS |
| Architecture | x86_64 |
| Ansible Core | 2.16.3 |
| Python | 3.12.3 |
| Hyperviseur | KVM/QEMU |
| Gestionnaire | libvirt |
| Réseau | default (NAT) |
| Interface virtuelle | virbr0 |
| Sous-réseau | 192.168.122.0/24 |
| Passerelle | 192.168.122.1 |
| Authentification | SSH par clé |

### 4.2. Machines cibles actuelles

| Machine | Adresse IP | Système | RAM | vCPU | Disque |
|---|---|---|---:|---:|---:|
| web01 | 192.168.122.105 | Ubuntu 24.04.5 LTS | 1 Gio | 1 | 12 Gio |
| db01 | 192.168.122.46 | Rocky Linux 9.9 | 1 Gio | 1 | 15 Gio |
| s301 | 192.168.122.123 | Ubuntu 24.04.5 LTS | 1,5 Gio | 1 | 20 Gio |

Les adresses IP correspondent à l'environnement de validation.
Elles peuvent changer après une reconstruction.

### 4.3. Services déployés

| Machine | Groupe Ansible | Service | Port |
|---|---|---|---|
| web01 | webservers | Nginx | 8080 |
| db01 | dbservers | PostgreSQL | 5432 |
| s301 | objectstorage | MinIO S3 | 9000 |
| s301 | objectstorage | Console MinIO | 9001 |

PostgreSQL écoute uniquement sur les interfaces locales de db01.

### 4.4. Schéma d'architecture

```mermaid
flowchart TD
    A["Contrôleur Ansible<br/>Ubuntu 24.04 LTS"]
    B["KVM / libvirt<br/>virbr0 - 192.168.122.0/24"]

    A -->|"SSH / Ansible"| B

    B --> W["web01<br/>192.168.122.105<br/>Ubuntu"]
    B --> D["db01<br/>192.168.122.46<br/>Rocky Linux"]
    B --> S["s301<br/>192.168.122.123<br/>Ubuntu"]

    W --> N["Nginx : 8080"]
    D --> P["PostgreSQL : 5432"]
    S --> M["MinIO : 9000 / 9001"]

    M --> R["raw"]
    M --> T["processed"]
    M --> H["warehouse"]
```

### 4.5. Authentification

Le compte clouduser est utilisé pour les connexions SSH.

La clé privée reste sur le contrôleur :

    ~/.ssh/bd2c_tp2

Les inventaires référencent uniquement son chemin.

Le compte etudiant est utilisé dans les exercices de gestion
des utilisateurs et dans le rôle common.

---

## 5. Arborescence du projet

```text
tp3-Ansible/
├── README.md
├── captures/
├── preuves/
│   ├── ex07/
│   ├── ex08/
│   ├── ex09/
│   ├── ex10/
│   ├── ex11/
│   ├── ex12/
│   └── ex13/
└── source/
    ├── ansible.cfg
    ├── requirements.yml
    ├── site.yml
    ├── message.txt
    ├── inventory/
    │   ├── hosts.ini
    │   ├── hosts.yml
    │   ├── group_vars/
    │   │   ├── all/
    │   │   │   ├── main.yml
    │   │   │   └── users.yml
    │   │   ├── webservers.yml
    │   │   ├── dbservers/
    │   │   │   └── vault.yml
    │   │   └── objectstorage/
    │   │       └── vault.yml
    │   └── host_vars/
    │       └── web01.yml
    ├── playbooks/
    │   ├── common.yml
    │   ├── facts.yml
    │   ├── loops.yml
    │   ├── multiplatform.yml
    │   ├── web.yml
    │   └── validate.yml
    ├── templates/
    │   ├── index.html.j2
    │   └── nginx.conf.j2
    └── roles/
        ├── common/
        ├── nginx/
        ├── postgresql/
        └── minio/
```

Chaque rôle possède une structure issue d'Ansible Galaxy,
avec notamment defaults, tasks, handlers, vars, meta et tests.

Les rôles nginx et minio possèdent également des templates.

Les binaires MinIO sont conservés localement dans
roles/minio/files/ et sont exclus du dépôt Git.

---

## 6. Prérequis et installation

### 6.1. Installation du contrôleur

Sur Ubuntu :

```bash
sudo apt update

sudo apt install -y \
    qemu-kvm \
    libvirt-daemon-system \
    libvirt-clients \
    virtinst \
    cloud-image-utils \
    ansible \
    openssh-client \
    git
```

Activer libvirt :

```bash
sudo systemctl enable --now libvirtd

sudo usermod -aG libvirt,kvm "$USER"
```

Une nouvelle session utilisateur est nécessaire après
la modification des groupes.

Vérifier l'environnement :

```bash
id

sudo virt-host-validate qemu

virsh list --all

virsh net-list --all

ansible --version
```

### 6.2. Récupération du projet

```bash
git clone https://github.com/oumarhamid/-BD2C-Virtualisation-Cloud.git

cd ./-BD2C-Virtualisation-Cloud/tp3-Ansible/source
```

### 6.3. Installation des collections Ansible

Le fichier requirements.yml contient :

```yaml
---
collections:
  - name: community.postgresql
    version: "3.3.0"
```

Installation :

```bash
ansible-galaxy collection install -r requirements.yml
```

Vérification :

```bash
ansible-galaxy collection list
```

### 6.4. Configuration Ansible

Le fichier ansible.cfg contient :

```ini
[defaults]
inventory = inventory/hosts.yml
roles_path = roles
host_key_checking = True
```

La vérification des clés d'hôtes SSH reste activée.

---

## 7. Réalisation des exercices

### Exercice 1 — Architecture et connexion

#### Objectif

Préparer le contrôleur Ansible et les machines cibles.

Les trois machines virtuelles sont accessibles par SSH
avec une authentification par clé.

Dans l'environnement reconstruit, les machines ont été
provisionnées avec Cloud-Init à partir d'images Cloud.

#### Vérifications

```bash
virsh list --all

virsh net-list --all

virsh domifaddr web01

virsh domifaddr db01

virsh domifaddr s301
```

Connexion SSH :

```bash
ssh -i ~/.ssh/bd2c_tp2 clouduser@192.168.122.105
```

Adapter l'adresse IP à la machine démarrée.

#### Questions de compréhension

Pourquoi Ansible est-il agentless ?

Ansible communique avec les machines distantes via SSH.
Aucun agent Ansible permanent n'est nécessaire sur les cibles.

Pourquoi SSH et Python ?

SSH assure la communication distante sécurisée.
Python permet l'exécution de la plupart des modules Ansible.

#### Historique

Dans l'environnement initial, les trois machines utilisaient
Ubuntu et le compte etudiant.

Les empreintes SSH ED25519, RSA et ECDSA avaient été
comparées avec les clés publiques des disques virtuels
à l'aide de virt-cat.

Cette vérification historique ne remplace pas la vérification
des nouvelles clés d'hôtes après reconstruction.

---

### Exercice 2 — Inventaires

#### Objectif

Organiser les machines cibles en groupes fonctionnels.

Deux formats d'inventaire sont disponibles :

- inventory/hosts.ini
- inventory/hosts.yml

L'inventaire YAML est utilisé par défaut.

#### Groupes

| Groupe | Machine |
|---|---|
| webservers | web01 |
| dbservers | db01 |
| objectstorage | s301 |
| fsaccloud | Groupe parent |

#### Inventaire YAML actuel

```yaml
all:
  vars:
    ansible_user: clouduser
    ansible_ssh_private_key_file: ~/.ssh/bd2c_tp2

  children:
    webservers:
      hosts:
        web01:
          ansible_host: 192.168.122.105

    dbservers:
      hosts:
        db01:
          ansible_host: 192.168.122.46

    objectstorage:
      hosts:
        s301:
          ansible_host: 192.168.122.123

    fsaccloud:
      children:
        webservers:
        dbservers:
        objectstorage:
```

#### Vérification des inventaires

```bash
ansible-inventory -i inventory/hosts.ini --graph

ansible-inventory -i inventory/hosts.yml --graph
```

#### Test de connexion

```bash
ansible webservers -m ping

ansible dbservers -m ping --ask-vault-pass

ansible objectstorage -m ping --ask-vault-pass
```

| Machine | Résultat |
|---|---|
| web01 | SUCCESS - pong |
| db01 | SUCCESS - pong |
| s301 | SUCCESS - pong |

Les tests ont été effectués successivement.

#### Questions de compréhension

Le ping Ansible utilise-t-il ICMP ?

Non. Il vérifie la connexion distante et la capacité
à exécuter un module Python sur la cible.

Quelle différence entre INI et YAML ?

INI utilise des sections et une syntaxe simple.
YAML représente les données de manière hiérarchique.

---

### Exercice 3 — Commandes ad hoc

#### Objectif

Administrer les machines sans créer de playbook.

#### Commandes de consultation

```bash
ansible web01 -m ping

ansible web01 -m command -a "hostname"

ansible web01 -m command -a "uptime"

ansible web01 -m command -a "df -h"

ansible web01 -m setup

ansible web01 -m setup -a "filter=ansible_memtotal_mb"

ansible web01 -m setup -a "filter=ansible_distribution*"
```

#### Commandes de configuration

```bash
ansible web01 -b -m package \
  -a "name=git state=present"

ansible web01 -b -m package \
  -a "name=curl state=present"

ansible web01 -b -m file \
  -a "path=/opt/bd2c state=directory mode=0755"

ansible web01 -b -m file \
  -a "path=/opt/fsaccloud state=directory mode=0755"

ansible web01 -b -m user \
  -a "name=etudiant state=present"

ansible web01 -b -m copy \
  -a "src=message.txt dest=/opt/fsaccloud/message.txt mode=0644"
```

Ces commandes peuvent être adaptées aux autres cibles.

Ajouter --ask-vault-pass pour les groupes possédant
des variables chiffrées.

#### Comparaison des modules

| Module | Fonction |
|---|---|
| command | Exécution sans interpréteur shell |
| shell | Exécution avec interpréteur shell |
| package | Gestion des paquets |
| file | Gestion des fichiers et répertoires |
| user | Gestion des utilisateurs |
| copy | Copie de fichiers |
| setup | Collecte des facts |

#### Comparaison command et shell

```bash
ansible web01 -m command -a 'echo bonjour | tr a-z A-Z'

ansible web01 -m shell -a 'echo bonjour | tr a-z A-Z'
```

Résultats :

- command : bonjour | tr a-z A-Z
- shell : BONJOUR

#### Résultats historiques

Les six opérations de configuration suivantes ont été
réexécutées sur les trois anciennes machines :

- Installation de Git.
- Installation de Curl.
- Création de /opt/bd2c.
- Création de /opt/fsaccloud.
- Création du compte etudiant.
- Copie de message.txt.

Les 18 opérations de réexécution ont retourné
changed=false.

---

### Exercice 4 — Premier playbook

#### Objectif

Automatiser plusieurs tâches dans un playbook YAML.

Fichier :

    playbooks/common.yml

Le playbook permet de :

- Installer git, curl et vim.
- Créer /opt/fsaccloud.
- Créer le groupe bd2c.
- Créer l'utilisateur etudiant.
- Associer l'utilisateur au groupe bd2c.
- Créer /opt/fsaccloud/info.txt.

#### Commandes

```bash
ansible-playbook playbooks/common.yml \
  --syntax-check --ask-vault-pass

ansible-playbook playbooks/common.yml \
  --limit web01 --check --diff --ask-vault-pass

ansible-playbook playbooks/common.yml \
  --limit web01 --ask-vault-pass
```

#### Résultats historiques

| Cible | OK | Changed initial | Changed suivant | Failed |
|---|---:|---:|---:|---:|
| web01 | 7 | 3 | 0 | 0 |
| db01 | 7 | 3 | 0 | 0 |
| s301 | 7 | 3 | 0 | 0 |

Le fichier info.txt contient FSACCloud et possède
les permissions 0644.

#### Questions de compréhension

Un play définit les machines cibles et les tâches
à exécuter.

Une task représente une opération réalisée avec
un module Ansible.

L'option become permet l'élévation de privilèges.

Le mode check simule les modifications lorsque
les modules utilisés le prennent en charge.

Le mode diff affiche les différences disponibles.

---

### Exercice 5 — Variables et facts

#### Objectif

Paramétrer les configurations et exploiter les
informations collectées sur les machines.

Fichiers :

- inventory/group_vars/all/main.yml
- inventory/host_vars/web01.yml
- playbooks/facts.yml

Variables communes :

- project_name : FSACCloud
- project_directory : /opt/fsaccloud
- common_packages : git, curl, vim

Variable spécifique à web01 :

    server_role: web

#### Commandes

```bash
ansible web01 -m setup \
  -a "filter=ansible_distribution*"

ansible-playbook playbooks/facts.yml \
  --limit web01 --ask-vault-pass
```

#### Résultats historiques

| Cible | Projet | Distribution | Rôle spécifique | OK |
|---|---|---|---|---:|
| web01 | FSACCloud | Ubuntu | web | 3 |
| db01 | FSACCloud | Ubuntu | Non applicable | 2 |
| s301 | FSACCloud | Ubuntu | Non applicable | 2 |

Ces résultats correspondent à l'ancienne infrastructure.

Dans l'infrastructure reconstruite, db01 utilise
Rocky Linux.

#### Questions de compréhension

Une variable est une donnée définie pour paramétrer
une configuration.

Un fact est une information collectée automatiquement
sur une machine cible.

L'externalisation des variables améliore la maintenance
et la réutilisation des playbooks.

---

### Exercice 6 — Conditions et boucles

#### Objectif

Adapter les tâches aux systèmes d'exploitation
et automatiser les opérations répétitives.

Fichiers :

- playbooks/multiplatform.yml
- playbooks/loops.yml
- inventory/group_vars/all/users.yml

Le playbook multiplatform.yml utilise :

- APT pour la famille Debian.
- DNF pour la famille RedHat.
- Les facts Ansible.
- Les conditions when.
- Les boucles loop.

Le playbook loops.yml permet de gérer :

- Les paquets git, curl et vim.
- Les groupes bd2c et developers.
- Les utilisateurs dev01, dev02 et admin01.

#### Commandes

```bash
ansible-playbook playbooks/multiplatform.yml \
  --limit web01 --ask-vault-pass

ansible-playbook playbooks/loops.yml \
  --limit web01 --ask-vault-pass
```

#### Résultats historiques

| Cible | Playbook | OK | Changed | Skipped | Failed |
|---|---|---:|---:|---:|---:|
| web01 | multiplatform | 5 | 2 | 1 | 0 |
| db01 | multiplatform | 5 | 2 | 1 | 0 |
| s301 | multiplatform | 5 | 2 | 1 | 0 |
| web01 | loops | 4 | 1 | 0 | 0 |
| db01 | loops | 4 | 1 | 0 | 0 |
| s301 | loops | 4 | 1 | 0 | 0 |

La branche APT a été validée sur les anciennes machines.

La branche DNF du playbook multiplatform.yml n'avait
pas été exécutée lors de cette validation initiale.

Le rôle PostgreSQL utilise ensuite DNF avec succès
sur la nouvelle machine Rocky Linux.

#### Questions de compréhension

When permet de conditionner l'exécution d'une tâche.

Loop permet de répéter une tâche sur plusieurs éléments.

Item représente l'élément courant de la boucle.

---

### Exercice 7 — Déploiement du serveur Nginx

#### Objectif

Automatiser l'installation et la configuration
d'un serveur Web.

Machine cible :

    web01

Fichier :

    playbooks/web.yml

Les tâches permettent de :

- Installer Nginx.
- Démarrer le service.
- Activer son démarrage automatique.
- Créer le répertoire du site.
- Déployer la page Web FSACCloud.
- Configurer le virtual host.

#### Configuration finale

| Paramètre | Valeur |
|---|---|
| Version Nginx | 1.24.0 |
| Port | 8080 |
| Server name | fsaccloud.local |
| Document root | /var/www/fsaccloud |
| Virtual host | /etc/nginx/conf.d/fsaccloud.conf |

#### Validation

```bash
curl -fsS -i \
  -H "Host: fsaccloud.local" \
  http://192.168.122.105:8080
```

Résultat :

    HTTP/1.1 200 OK

La configuration Nginx est validée avec nginx -t.

Le service est actif et activé au démarrage.

#### Preuves

- preuves/ex07/01-service-nginx.txt
- preuves/ex07/02-validation-http.txt

---

### Exercice 8 — Templates Jinja2

#### Objectif

Générer des configurations dynamiques à partir
de variables et de facts Ansible.

Fichiers :

- templates/index.html.j2
- templates/nginx.conf.j2
- inventory/group_vars/webservers.yml

Les templates sont également intégrés au rôle nginx.

#### Variables Web

```yaml
---
project_name: FSACCloud
web_port: 8080
server_name: fsaccloud.local
document_root: /var/www/fsaccloud
```

#### Informations dynamiques de la page

- Nom du projet.
- Nom de la machine.
- Distribution Linux.
- Adresse IP.
- Mémoire disponible pour le système.

#### Résultat observé

```text
Bienvenue sur FSACCloud

Serveur : web01
Distribution : Ubuntu
IP : 192.168.122.105
Memoire : 961 Mo
```

Le template Nginx permet de modifier le port,
le nom du serveur et le répertoire du site
sans modifier directement la configuration générée.

#### Preuves

- preuves/ex08/01-templates-jinja2.txt
- preuves/ex08/02-fichiers-generes.txt

---

### Exercice 9 — Handlers

#### Objectif

Déclencher une action uniquement lorsqu'une tâche
modifie une configuration.

Le rôle nginx utilise des handlers pour :

1. Vérifier la configuration avec nginx -t.
2. Recharger le service Nginx.

Le mécanisme notify déclenche les handlers lorsque
le template du virtual host est modifié.

#### Test de modification

```bash
ansible-playbook site.yml \
  --limit webservers \
  --extra-vars "web_port=8081" \
  --ask-vault-pass
```

Vérification :

```bash
curl -fsS \
  -H "Host: fsaccloud.local" \
  http://192.168.122.105:8081
```

Résultat :

    ok=14 changed=2 unreachable=0 failed=0

#### Restauration du port initial

```bash
ansible-playbook site.yml \
  --limit webservers \
  --ask-vault-pass
```

Vérification :

```bash
curl -fsS \
  -H "Host: fsaccloud.local" \
  http://192.168.122.105:8080
```

Les handlers ont été exécutés lors de la modification
et de la restauration du port.

#### Preuves

- preuves/ex09/01-declenchement-handlers.txt
- preuves/ex09/02-restauration-port.txt
- preuves/ex09/03-validation-http.txt

---

### Exercice 10 — Organisation en rôles

#### Objectif

Structurer les configurations en composants
réutilisables et maintenables.

Quatre rôles ont été créés :

- common
- nginx
- postgresql
- minio

#### Rôle common

Responsabilités :

- Installer les outils de base.
- Créer /opt/fsaccloud.
- Créer le groupe bd2c.
- Créer et configurer le compte etudiant.
- Créer le fichier info.txt.

#### Rôle nginx

Responsabilités :

- Installer Nginx.
- Gérer le service.
- Générer la page Web.
- Générer le virtual host.
- Valider et recharger la configuration.

#### Organisation du playbook principal

Le fichier site.yml orchestre les quatre rôles.

```yaml
---
- name: Configuration commune FSACCloud
  hosts: all
  become: true
  roles:
    - common

- name: Deploiement des serveurs Web
  hosts: webservers
  become: true
  roles:
    - nginx

- name: Deploiement des serveurs de bases de donnees
  hosts: dbservers
  become: true
  roles:
    - postgresql

- name: Deploiement des serveurs de stockage objet
  hosts: objectstorage
  become: true
  roles:
    - minio
```

#### Idempotence du serveur Web

```bash
ansible-playbook site.yml \
  --limit webservers \
  --ask-vault-pass
```

Résultat final :

    web01 : ok=12 changed=0 unreachable=0 failed=0

#### Preuves

- preuves/ex10/01-architecture-roles.txt
- preuves/ex10/02-idempotence-nginx.txt

---

### Exercice 11 — PostgreSQL et Ansible Vault

#### Objectif

Automatiser le déploiement d'un serveur de bases
de données et protéger les informations sensibles.

Machine cible :

    db01 — Rocky Linux 9.9

Rôle :

    roles/postgresql/

#### Configuration

| Paramètre | Valeur |
|---|---|
| Version PostgreSQL | 13.23 |
| Service | postgresql |
| Port | 5432 |
| Adresse d'écoute | localhost |
| Répertoire de données | /var/lib/pgsql/data |
| Permissions des données | 0700 |
| Base de données | fsaccloud |
| Propriétaire de la base | postgres |
| Compte applicatif | fsacapp |
| Schéma applicatif | app |
| Propriétaire du schéma | fsacapp |

#### Dépendances

- postgresql-server
- python3-psycopg2
- acl
- community.postgresql

#### Fonctionnement du rôle

1. Installer PostgreSQL et ses dépendances.
2. Initialiser le cluster si nécessaire.
3. Démarrer et activer PostgreSQL.
4. Créer la base fsaccloud.
5. Créer le compte applicatif fsacapp.
6. Autoriser la connexion à la base.
7. Créer le schéma app.

#### Gestion du secret

Le mot de passe applicatif est défini dans :

    inventory/group_vars/dbservers/vault.yml

Variable :

    vault_db_password

Le fichier est chiffré avec Ansible Vault.

Les tâches manipulant le mot de passe utilisent :

```yaml
no_log: true
```

#### Déploiement

```bash
ansible-playbook site.yml \
  --limit dbservers \
  --ask-vault-pass
```

#### Validation

```bash
ansible dbservers -b --ask-vault-pass \
  -m command -a "pg_isready"
```

Résultat :

    /var/run/postgresql:5432 - accepting connections

#### Privilèges du compte applicatif

| Privilège | Valeur |
|---|---|
| LOGIN | true |
| SUPERUSER | false |
| CREATEDB | false |
| CREATEROLE | false |
| CONNECT sur fsaccloud | true |

Le compte fsacapp possède le schéma app.

Le privilège CONNECT a été vérifié.

Une authentification réelle avec le mot de passe
applicatif n'a pas été directement testée.

#### Idempotence

    db01 : ok=14 changed=0 unreachable=0 failed=0

#### Preuves

- preuves/ex11/01-service-postgresql.txt
- preuves/ex11/02-base-roles-schemas.txt
- preuves/ex11/03-protection-vault.txt
- preuves/ex11/04-idempotence-postgresql.txt

---

### Exercice 12 — Déploiement de MinIO

#### Objectif

Automatiser le déploiement d'un stockage objet
compatible avec l'API Amazon S3.

Machine cible :

    s301 — Ubuntu 24.04.5 LTS

Rôle :

    roles/minio/

#### Configuration

| Paramètre | Valeur |
|---|---|
| Service | minio |
| Utilisateur système | minio |
| Groupe système | minio |
| Compte administrateur | fsacadmin |
| API S3 | 9000 |
| Console Web | 9001 |
| Répertoire de données | /srv/minio/data |
| Permissions des données | 0750 |
| Fichier de configuration | /etc/minio.env |
| Permissions de configuration | 0600 |
| Binaire serveur | /usr/local/bin/minio |
| Binaire client | /usr/local/bin/mc |

#### Buckets

| Bucket | Utilisation |
|---|---|
| raw | Données brutes |
| processed | Données traitées |
| warehouse | Données finales |

#### Binaires MinIO

Les binaires du serveur MinIO et du client mc
ont été compilés localement à partir des sources.

Le serveur correspond au code source associé à :

    RELEASE.2025-10-15T17-29-55Z

Les binaires obtenus affichent DEVELOPMENT.GOGET.

| Binaire | Runtime Go | Taille approximative |
|---|---|---|
| minio | go1.24.8 | 145 Mio |
| mc | go1.26.12 | 43 Mio |

Ils sont conservés localement dans :

    roles/minio/files/

Le fichier SHA256SUMS contient leurs empreintes.

Ces empreintes permettent de vérifier l'intégrité
des binaires utilisés dans le laboratoire.

Elles ne constituent pas une signature officielle
de l'éditeur.

#### Vérification des binaires

```bash
(
  cd roles/minio/files
  sha256sum -c SHA256SUMS
)
```

Les binaires sont exclus de Git afin d'éviter
la publication de fichiers volumineux.

#### Protection des secrets

Le mot de passe administrateur est stocké dans :

    inventory/group_vars/objectstorage/vault.yml

Variable :

    vault_minio_root_password

Le rôle vérifie que le secret contient au moins
32 caractères alphanumériques.

Le template minio.env.j2 utilise les variables
Ansible et ne contient aucun mot de passe en clair.

Le fichier généré sur la cible est protégé
avec les permissions 0600.

#### Fonctionnement du rôle

1. Vérifier les empreintes des binaires locaux.
2. Vérifier le secret MinIO.
3. Créer le groupe et l'utilisateur système.
4. Créer le répertoire de stockage.
5. Installer les binaires minio et mc.
6. Générer le fichier de configuration.
7. Générer le service systemd.
8. Démarrer et activer le service.
9. Attendre la disponibilité de MinIO.
10. Identifier les buckets existants.
11. Créer uniquement les buckets manquants.

#### Déploiement

```bash
ansible-playbook site.yml \
  --limit objectstorage \
  --ask-vault-pass
```

#### Vérification HTTP

```bash
curl -fsS -o /dev/null -w "HTTP %{http_code}\n" \
  http://192.168.122.123:9000/minio/health/live

curl -fsS -o /dev/null -w "HTTP %{http_code}\n" \
  http://192.168.122.123:9000/minio/health/ready

curl -fsS -o /dev/null -w "HTTP %{http_code}\n" \
  http://192.168.122.123:9001/
```

Résultats observés :

| Test | Résultat |
|---|---|
| Service systemd | active |
| Démarrage automatique | enabled |
| Health live | HTTP 200 |
| Health ready | HTTP 200 |
| Console Web | HTTP 200 |

#### Test fonctionnel S3

Le test de stockage a réalisé les opérations suivantes :

1. Création d'un fichier de 32 octets.
2. Envoi vers le bucket raw.
3. Vérification des métadonnées de l'objet.
4. Téléchargement de l'objet.
5. Comparaison des empreintes SHA256.
6. Comparaison du contenu avec cmp.
7. Suppression de l'objet de test.

Empreinte SHA256 obtenue pour les deux fichiers :

    8ebd19bbaafcdbd168fd2d8a49fd0f8bffa20f1664e809a734d5eef367a75219

Résultat :

    INTEGRITE : OK
    TEST STOCKAGE S3 : REUSSI

#### Idempotence

    s301 : ok=20 changed=0 unreachable=0 failed=0 skipped=1

La création des buckets est ignorée lorsqu'ils
existent déjà.

#### Preuves

- preuves/ex12/01-service-minio.txt
- preuves/ex12/02-buckets-minio.txt
- preuves/ex12/03-test-stockage-s3.txt
- preuves/ex12/04-idempotence-minio.txt

---

### Exercice 13 — Intégration et validation

#### Objectif

Vérifier les configurations et les services
déployés par le playbook principal.

Fichiers :

- site.yml
- playbooks/validate.yml

#### Vérification syntaxique

```bash
ansible-playbook site.yml \
  --syntax-check --ask-vault-pass

ansible-playbook playbooks/validate.yml \
  --syntax-check --ask-vault-pass
```

Les deux vérifications syntaxiques ont réussi.

#### Validation de la configuration commune

Le playbook vérifie la présence du fichier :

    /opt/fsaccloud/info.txt

#### Validation Nginx

- Vérification de la réponse HTTP.
- Vérification du contenu HTML.
- Vérification du nom du serveur.

#### Validation PostgreSQL

- Vérification de la disponibilité.
- Vérification du compte applicatif.
- Vérification des attributs du rôle.

#### Validation MinIO

- Vérification de la disponibilité de l'API.
- Récupération des buckets.
- Vérification des trois buckets FSACCloud.

#### Commandes de validation

```bash
ansible-playbook playbooks/validate.yml \
  --limit webservers --ask-vault-pass

ansible-playbook playbooks/validate.yml \
  --limit dbservers --ask-vault-pass

ansible-playbook playbooks/validate.yml \
  --limit objectstorage --ask-vault-pass
```

#### Résultats

| Machine | OK | Changed | Unreachable | Failed |
|---|---:|---:|---:|---:|
| web01 | 6 | 0 | 0 | 0 |
| db01 | 7 | 0 | 0 | 0 |
| s301 | 8 | 0 | 0 | 0 |
| Total | 21 | 0 | 0 | 0 |

Les validations ont été réalisées individuellement
sur les trois machines.

#### Preuves

- preuves/ex13/01-inventaires.txt
- preuves/ex13/02-syntaxe-site.txt
- preuves/ex13/03-syntaxe-validation.txt
- preuves/ex13/04-validation-nginx.txt
- preuves/ex13/05-validation-postgresql.txt
- preuves/ex13/06-validation-minio.txt

---

## 8. Résultats globaux d'idempotence

Les rôles ont été réexécutés sur les machines
déjà configurées.

| Machine | Rôles | OK | Changed | Unreachable | Failed |
|---|---|---:|---:|---:|---:|
| web01 | common, nginx | 12 | 0 | 0 | 0 |
| db01 | common, postgresql | 14 | 0 | 0 | 0 |
| s301 | common, minio | 20 | 0 | 0 | 0 |
| Total | | 46 | 0 | 0 | 0 |

L'idempotence est démontrée individuellement
pour les trois groupes de machines.

### Signification des états Ansible

| État | Signification |
|---|---|
| ok | Tâche réussie |
| changed | Modification signalée |
| failed | Échec |
| unreachable | Cible inaccessible |
| skipped | Tâche ignorée |
| rescued | Échec traité par un bloc rescue |
| ignored | Échec explicitement ignoré |

Dans le récapitulatif, ok inclut les tâches
réussies ayant également retourné changed.

Les modules command, shell et script peuvent
signaler changed même pour des consultations.

---

## 9. Gestion de la sécurité

### 9.1. Ansible Vault

Les fichiers suivants sont chiffrés :

```text
inventory/group_vars/dbservers/vault.yml
inventory/group_vars/objectstorage/vault.yml
```

En-tête observé :

    $ANSIBLE_VAULT;1.1;AES256

Pour modifier un secret :

```bash
EDITOR=nano ansible-vault edit \
  inventory/group_vars/dbservers/vault.yml
```

Ou :

```bash
EDITOR=nano ansible-vault edit \
  inventory/group_vars/objectstorage/vault.yml
```

Les mots de passe Vault ne sont pas enregistrés
dans le dépôt.

### 9.2. Protection des journaux

Les tâches manipulant des informations sensibles
utilisent no_log: true.

Les preuves ne doivent pas contenir :

- De mots de passe en clair.
- De clés privées SSH.
- De jetons d'accès.
- De contenu Vault déchiffré.

### 9.3. Exclusions Git

Le fichier .gitignore principal exclut notamment :

- Les images ISO.
- Les disques virtuels.
- Les clés privées.
- Les fichiers .env.
- Les environnements Python.
- Les caches et fichiers temporaires.

Le fichier roles/minio/files/.gitignore exclut :

```gitignore
/minio
/mc
```

### 9.4. Audit avant publication

Les contrôles effectués ont confirmé :

- La présence des deux fichiers Vault chiffrés.
- L'exclusion des binaires MinIO.
- L'utilisation de no_log sur les tâches sensibles.
- L'absence de clé privée détectée dans les fichiers texte.
- L'inclusion des 23 preuves textuelles.

Ces contrôles constituent un audit préliminaire
du contenu courant et non un audit exhaustif
de l'historique Git.

---

## 10. Reconstruction de l'environnement

Cette procédure permet de préparer une nouvelle
installation à partir du dépôt Git.

### 10.1. Infrastructure

Installer KVM, libvirt, Ansible et Cloud-Init.

Créer ou restaurer les trois machines virtuelles :

- web01 : Ubuntu 24.04 LTS.
- db01 : Rocky Linux 9.
- s301 : Ubuntu 24.04 LTS.

Utiliser les principes de provisionnement du TP2.

Configurer le compte clouduser, Python, SSH
et l'accès sudo nécessaire à Ansible.

Les images de disques et les machines virtuelles
ne sont pas stockées dans Git.

### 10.2. Clé SSH

En cas de nouvelle installation sans clé existante :

```bash
mkdir -p ~/.ssh

chmod 700 ~/.ssh

ssh-keygen -t ed25519 \
  -f ~/.ssh/bd2c_tp2 \
  -C "bd2c-cloud"
```

Ne pas écraser une clé existante encore utilisée.

La clé publique doit être injectée dans les
machines via Cloud-Init ou un autre mécanisme
d'administration autorisé.

La clé privée reste sur le contrôleur.

### 10.3. Inventaires

Récupérer les adresses IP :

```bash
virsh domifaddr web01

virsh domifaddr db01

virsh domifaddr s301
```

Adapter les deux fichiers :

```text
inventory/hosts.ini
inventory/hosts.yml
```

Vérifier les empreintes des nouvelles clés d'hôtes
SSH avant de les accepter.

### 10.4. Dépendances

```bash
ansible-galaxy collection install -r requirements.yml
```

### 10.5. Secrets

Utiliser les fichiers Vault existants si le mot
de passe de déchiffrement est disponible.

Dans le cas contraire, sauvegarder les anciens
fichiers chiffrés hors du dépôt de travail et
créer de nouveaux fichiers Vault.

```bash
ansible-vault create \
  inventory/group_vars/dbservers/vault.yml

ansible-vault create \
  inventory/group_vars/objectstorage/vault.yml
```

Variables nécessaires :

- vault_db_password
- vault_minio_root_password

Ne jamais enregistrer les valeurs réelles
dans le README ou dans les preuves.

### 10.6. Restauration des binaires MinIO

Les binaires minio et mc doivent être récupérés
depuis une sauvegarde locale fiable ou reconstruits
à partir de leurs sources.

Les placer dans :

```text
roles/minio/files/minio
roles/minio/files/mc
```

Puis vérifier :

```bash
(
  cd roles/minio/files
  sha256sum -c SHA256SUMS
)
```

Une reconstruction avec une autre version ou
un autre environnement de compilation peut
produire des empreintes différentes.

Toute modification des binaires et des empreintes
doit être contrôlée et documentée.

### 10.7. Déploiement séquentiel

Démarrer une machine à la fois lorsque les
ressources mémoire sont limitées.

Exemple pour web01 :

```bash
virsh start web01

ansible webservers -m ping

ansible-playbook site.yml \
  --limit webservers --ask-vault-pass

ansible-playbook playbooks/validate.yml \
  --limit webservers --ask-vault-pass

virsh shutdown web01
```

Attendre l'arrêt complet avant de démarrer
la machine suivante.

Répéter la procédure pour db01 et s301 avec
leurs groupes Ansible respectifs.

Ajouter --ask-vault-pass aux commandes ad hoc
pour les groupes dbservers et objectstorage.

### 10.8. Déploiement global

Lorsque toutes les machines sont démarrées,
accessibles et disposent de ressources suffisantes :

```bash
ansible all -m ping --ask-vault-pass

ansible-playbook site.yml --ask-vault-pass

ansible-playbook playbooks/validate.yml \
  --ask-vault-pass
```

Le déploiement simultané constitue une possibilité
offerte par l'architecture.

Il n'a pas été validé dans l'environnement local
utilisé pour les preuves finales.

---

## 11. Captures et preuves

### Captures d'écran

Le répertoire captures/ conserve les preuves
visuelles des exercices.

Les captures historiques des exercices 1 à 6
sont complétées par 16 nouvelles captures
relatives aux exercices 7 à 13.

### Preuves textuelles

| Exercice | Nombre de preuves |
|---|---:|
| E07 — Nginx | 2 |
| E08 — Jinja2 | 2 |
| E09 — Handlers | 3 |
| E10 — Rôles | 2 |
| E11 — PostgreSQL | 4 |
| E12 — MinIO | 4 |
| E13 — Intégration | 6 |
| Total | 23 |

### Audit des preuves

Depuis le répertoire source/ :

```bash
find ../preuves -type f | sort

find ../preuves -type f | wc -l

find ../preuves -type f -empty

grep -RnE \
  'ERROR!|UNREACHABLE!|FAILED!|failed=[1-9][0-9]*|unreachable=[1-9][0-9]*' \
  ../preuves || true
```

Résultats observés le 24 décembre 2026 :

- 23 preuves textuelles présentes.
- Aucun fichier vide.
- Aucune erreur correspondant aux motifs recherchés.

---

## 12. Fiche de révision pour l'examen

| Commande ou notion | Utilisation |
|---|---|
| ansible --version | Vérifier Ansible |
| ansible-inventory --graph | Visualiser les groupes |
| ansible all -m ping | Vérifier la connexion |
| ansible all -m setup | Collecter les facts |
| ansible-playbook | Exécuter un playbook |
| --limit | Restreindre les machines cibles |
| --syntax-check | Vérifier la syntaxe |
| --check | Simuler les modifications |
| --diff | Afficher les différences |
| -b | Élever les privilèges |
| --become-user | Choisir l'utilisateur cible |
| when | Définir une condition |
| loop | Répéter une tâche |
| register | Enregistrer un résultat |
| notify | Déclencher un handler |
| template | Générer un fichier Jinja2 |
| roles | Organiser les configurations |
| ansible-vault create | Créer un fichier chiffré |
| ansible-vault edit | Modifier un fichier chiffré |
| --ask-vault-pass | Fournir le mot de passe Vault |
| no_log | Masquer les informations sensibles |
| changed=0 | Indicateur d'idempotence |

### Erreurs courantes

#### No route to host

La machine peut être arrêtée ou son réseau
peut ne pas être encore disponible.

Vérifier :

```bash
virsh list --all

virsh domifaddr NOM_VM
```

#### Attempting to decrypt but no vault secrets found

Ansible tente de charger un fichier chiffré
sans disposer du mot de passe Vault.

Ajouter :

    --ask-vault-pass

#### Permission denied (publickey)

Vérifier :

- L'utilisateur SSH.
- Le chemin de la clé privée.
- La clé publique installée sur la cible.
- Les permissions SSH.

#### Erreur de vérification des clés d'hôtes

Vérifier l'identité de la machine et son empreinte.

Ne pas désactiver systématiquement la vérification
des clés d'hôtes.

#### Erreur de syntaxe YAML

Vérifier l'indentation et les structures YAML.

Utiliser :

```bash
ansible-playbook site.yml \
  --syntax-check --ask-vault-pass
```

---

## 13. Limites et conditions de réalisation

- Les exercices 1 à 6 disposent de résultats historiques.
- Tous les anciens exercices n'ont pas été réexécutés
  après la reconstruction de l'infrastructure.
- Les trois services ont été validés individuellement.
- Le fonctionnement simultané n'a pas été testé.
- Les adresses IP dépendent du réseau libvirt local.
- La branche DNF de l'ancien playbook multiplatform
  n'a pas fait l'objet d'une nouvelle validation dédiée.
- PostgreSQL écoute uniquement sur localhost.
- L'authentification PostgreSQL par mot de passe
  applicatif n'a pas été directement testée.
- MinIO et mc ont été compilés depuis leurs sources.
- La reconstruction exacte des binaires MinIO
  nécessite une procédure de compilation documentée.
- Les binaires ne sont pas distribués dans Git.
- MinIO utilise HTTP dans un réseau pédagogique privé.
- L'accès HTTP à la console a été vérifié, mais une
  connexion interactive à la console n'est pas démontrée.
- L'environnement n'est pas destiné à une mise
  en production sans durcissement complémentaire.

Les contraintes mémoire locales concernent les
conditions d'exécution et non les objectifs
de l'architecture FSACCloud.

---

## 14. Continuité avec le TP4

Les rôles Ansible développés dans ce TP constituent
une base pour le déploiement de services dans
des conteneurs LXC/LXD.

Les adaptations nécessaires concernent notamment :

- Les distributions des conteneurs.
- Les gestionnaires de paquets.
- Les chemins de données.
- Les volumes persistants.
- Les inventaires dynamiques.
- Le provisionnement Cloud-Init.
- L'automatisation avec Python et Jinja2.

L'objectif est de réutiliser les configurations
existantes sans réécrire intégralement les rôles.

---

## 15. Conclusion

Ce TP a permis de mettre en œuvre les principaux
mécanismes d'automatisation avec Ansible.

Les travaux couvrent les commandes ad hoc,
les inventaires, les playbooks, les variables,
les facts, les conditions, les boucles,
les templates, les handlers et les rôles.

Les services Nginx, PostgreSQL et MinIO ont été
déployés et validés sur leurs machines respectives.

La gestion des secrets repose sur Ansible Vault.

Les réexécutions des rôles ont démontré leur
idempotence sur les trois machines.

Les captures et les 23 preuves textuelles
documentent les résultats obtenus.

Cette infrastructure constitue une base pour
la poursuite du projet FSACCloud avec LXC/LXD
et Terraform.
