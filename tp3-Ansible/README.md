# TP N°3 — Ansible

## Automatisation et industrialisation des configurations

- Master : Big Data & Cloud Computing
- Module : Virtualisation et Cloud Computing
- Semestre : S3
- Année universitaire : 2026-2027
- Établissement : FSAC — Université Hassan II de Casablanca

## Exercice 1 — Architecture et connexion

### Contrôleur Ansible

- Système : Ubuntu 24.04.5 LTS
- Ansible Core : 2.16.3
- Hyperviseur : KVM/libvirt
- Réseau : default (NAT)
- Sous-réseau : 192.168.122.0/24

### Machines cibles

| Alias Ansible | VM libvirt | Hostname | Adresse IP | OS |
|---|---|---|---|---|
| web01 | bd2c-web | web01 | 192.168.122.181 | Ubuntu 24.04.5 LTS |
| db01 | bd2c-db | db01 | 192.168.122.144 | Ubuntu 24.04.5 LTS |
| s301 | bd2c-admin | admin01 | 192.168.122.114 | Ubuntu 24.04.5 LTS |

### Résultats des vérifications

Les trois machines cibles disposent de :

- Une connexion SSH fonctionnelle par clé.
- Python 3.12.3.
- Cloud-Init terminé avec le statut done.
- Un utilisateur etudiant disposant de sudo sans mot de passe.

### Adaptation de l'environnement

Les trois VM du TP2 sont réutilisées.
Ubuntu est conservé pour le serveur PostgreSQL au lieu de Rocky Linux 9.
Le compte etudiant remplace le compte clouduser de l'énoncé.
L'alias s301 désigne la machine admin01.
Les adresses IP sont adaptées à notre réseau réel.

### Questions de compréhension

**Pourquoi aucun agent Ansible ?**

Ansible utilise SSH pour communiquer avec les machines distantes.
Aucun agent Ansible permanent n'est nécessaire sur les cibles.

**Pourquoi Python et SSH ?**

SSH permet la communication sécurisée entre le contrôleur et les
cibles. Python permet l'exécution de la plupart des modules Ansible.

### Vérification des empreintes SSH

Les empreintes ED25519, RSA et ECDSA enregistrées dans known_hosts
ont été comparées aux clés publiques présentes sur les disques
des trois VM à l'aide de virt-cat.

Résultats :

- web01 : empreintes conformes.
- db01 : empreintes conformes.
- s301 : empreintes conformes.

Cette vérification a été réalisée après les connexions initiales,
sur les machines virtuelles arrêtées.

## Exercice 2 — Inventaires

### Fichiers réalisés

- inventory/hosts.ini : inventaire au format INI.
- inventory/hosts.yml : inventaire au format YAML.
- ansible.cfg : configuration du contrôleur Ansible.

L'inventaire YAML est utilisé par défaut.
La vérification des clés SSH reste activée.

### Groupes de machines

- webservers : web01.
- dbservers : db01.
- objectstorage : s301.
- fsaccloud : groupe parent des trois groupes précédents.

### Résultats des vérifications

Les deux inventaires présentent les mêmes groupes et les mêmes hôtes.

| Cible | Résultat Ansible |
|---|---|
| web01 | SUCCESS - pong |
| db01 | SUCCESS - pong |
| s301 | SUCCESS - pong |

Les tests ont été réalisés successivement en raison des
contraintes de mémoire du contrôleur.

### Comparaison INI et YAML

INI utilise des sections et une syntaxe simple.
YAML utilise une structure hiérarchique basée sur l'indentation.
Les deux formats permettent de définir des hôtes, des groupes
et des variables. YAML facilite la gestion des structures complexes.

### Questions de compréhension

**Le ping Ansible utilise-t-il ICMP ?**

Non. Il vérifie la connexion distante et l'exécution d'un
module Python sur la cible.

**Quelle différence entre groupe et hôte ?**

Un hôte représente une machine cible.
Un groupe rassemble plusieurs hôtes ou sous-groupes.


## Exercice 3 — Commandes ad hoc

### Manipulation guidée

    ansible all -m ping
    ansible all -m command -a "hostname"
    ansible all -m command -a "uptime"
    ansible all -m command -a "df -h"
    ansible all -m setup
    ansible all -m package -a "name=git state=present" -b
    ansible all -m file -a "path=/opt/bd2c state=directory mode=0755" -b

### Travail en autonomie

    ansible all -m setup -a "filter=ansible_memtotal_mb"
    ansible all -m setup -a "filter=ansible_distribution*"
    ansible all -m package -a "name=curl state=present" -b
    ansible all -m file -a "path=/opt/fsaccloud state=directory mode=0755" -b
    ansible all -m user -a "name=etudiant state=present" -b
    ansible all -m copy -a "src=message.txt dest=/opt/fsaccloud/message.txt mode=0644" -b
    ansible all -m command -a "cat /opt/fsaccloud/message.txt"

### Vérification de l'idempotence

| Opération | web01 | db01 | s301 |
|---|---|---|---|
| Git | changed=false | changed=false | changed=false |
| Curl | changed=false | changed=false | changed=false |
| Répertoire /opt/bd2c | changed=false | changed=false | changed=false |
| Répertoire /opt/fsaccloud | changed=false | changed=false | changed=false |
| Utilisateur etudiant | changed=false | changed=false | changed=false |
| Copie de message.txt | changed=false | changed=false | changed=false |

Les 18 opérations de réexécution ont réussi sans modification
supplémentaire.

### Comparaison des modules

| Module | Fonction |
|---|---|
| command | Exécuter une commande sans shell |
| shell | Exécuter une commande avec un shell |
| package | Gérer les paquets logiciels |
| file | Gérer les fichiers, répertoires et permissions |
| copy | Copier des fichiers vers les cibles |

### Comparaison pratique

    ansible db01 -m command -a 'echo bonjour | tr a-z A-Z'
    ansible db01 -m shell -a 'echo bonjour | tr a-z A-Z'

Résultats respectifs :

- command : bonjour | tr a-z A-Z
- shell : BONJOUR

### Questions de compréhension

**Différence entre command, package et file ?**

command exécute une commande directement.
package garantit l'état souhaité d'un paquet logiciel.
file garantit l'état souhaité d'un fichier ou d'un répertoire.

Les modules package et file permettent une gestion déclarative
et généralement idempotente.

L'option -b active l'élévation de privilèges (become).

### Adaptation de l'exécution

Les commandes ciblant all dans l'énoncé ont été exécutées
successivement sur web01, db01 et s301 en raison des
contraintes de mémoire du contrôleur.

## Exercice 4 — Premier playbook

### Objectif

Enchaîner plusieurs tâches Ansible dans un playbook YAML
afin d'automatiser la configuration commune des serveurs.

### Manipulation guidée

Le fichier playbooks/common.yml cible toutes les machines
de l'inventaire avec hosts: all et become: true.

Les tâches initiales permettent de :

- Installer les paquets git, curl et vim.
- Créer le répertoire /opt/fsaccloud avec le mode 0755.
- Créer ou maintenir l'utilisateur etudiant.

Commandes utilisées :

    ansible-playbook playbooks/common.yml --syntax-check
    ansible-playbook playbooks/common.yml --check --diff --limit web01
    ansible-playbook playbooks/common.yml --limit web01

La vérification syntaxique, la simulation et l'exécution
réelle initiale ont réussi sur web01.

Résultat de la simulation et de l'exécution initiale :

    ok=4 changed=0 unreachable=0 failed=0

### Travail en autonomie

Le playbook a été complété avec trois tâches :

- Création du groupe bd2c.
- Ajout de l'utilisateur etudiant au groupe bd2c.
- Création du fichier /opt/fsaccloud/info.txt.

Le paramètre append: true permet de conserver les autres
groupes de l'utilisateur, notamment sudo.

Le fichier info.txt contient FSACCloud et possède
les permissions 0644.

### Exécution et idempotence

Le playbook complet a été exécuté successivement sur les
trois cibles en raison des ressources mémoire disponibles.

| Cible | OK | Changed initial | Changed suivant | Failed | Unreachable |
|-------|---:|----------------:|----------------:|-------:|------------:|
| web01 | 7 | 3 | 0 | 0 | 0 |
| db01 | 7 | 3 | 0 | 0 | 0 |
| s301 | 7 | 3 | 0 | 0 | 0 |

Commandes de vérification utilisées :

    ansible-playbook playbooks/common.yml --limit web01
    ansible-playbook playbooks/common.yml --limit db01
    ansible-playbook playbooks/common.yml --limit s301

Chaque exécution a été répétée pour vérifier l'idempotence.

Les vérifications avec getent, id, cat et ls ont confirmé
sur les trois cibles :

- Groupe bd2c présent avec le GID 1003.
- Utilisateur etudiant membre des groupes bd2c et sudo.
- Fichier info.txt contenant FSACCloud.
- Propriétaire root:root et permissions 0644.

### Questions de compréhension

**Quelle est la différence entre play et task ?**

Un play définit les machines cibles et les tâches à
exécuter. Une task représente une opération réalisée
à l'aide d'un module Ansible.

Un playbook YAML contient un ou plusieurs plays.

**Que signifie become ?**

Become permet l'élévation des privilèges sur les machines
distantes, généralement avec sudo.

### Etats d'exécution

- ok : tâche réussie sans modification.
- changed : tâche réussie signalant une modification.
- failed : échec de la tâche.
- skipped : tâche ignorée.
- unreachable : machine cible inaccessible.

Dans le PLAY RECAP, ok inclut les tâches réussies
ayant également retourné changed.

Le module command peut signaler changed même pour
une commande de consultation.

### Limites du mode check

Le mode check est une simulation partielle.
Tous les modules ne prennent pas entièrement en charge
ce mode. Une simulation réussie ne garantit donc pas
le succès de l'exécution réelle.

Le mode diff affiche les différences lorsque le module
le permet.

### Conclusion

Le playbook common.yml permet de reproduire une
configuration commune sur les trois serveurs.

L'idempotence est démontrée sur chaque cible avec
changed=0, failed=0 et unreachable=0.

### Livrable

- playbooks/common.yml
- Captures de validation E04-01 à E04-07.


## Exercice 5 — Variables et facts

### Objectif

Paramétrer les configurations Ansible afin de faciliter
leur maintenance et leur réutilisation.

### Manipulation guidée

Collecte des informations relatives à la distribution :

    ansible all -m setup -a "filter=ansible_distribution*"

Les commandes ont été exécutées successivement sur les
trois cibles en raison des contraintes de mémoire.

Les trois machines utilisent Ubuntu 24.04 (noble).

Les variables communes sont définies dans
inventory/group_vars/all/main.yml :

- project_name : FSACCloud
- project_directory : /opt/fsaccloud
- common_packages : git, curl, vim

Le playbook playbooks/facts.yml utilise la variable
project_name et le fact ansible_facts.distribution.

### Travail en autonomie

Une variable spécifique server_role: web a été ajoutée
dans inventory/host_vars/web01.yml.

Une tâche debug conditionnelle affiche cette variable
uniquement sur web01.

### Vérification et résultats

| Cible | Projet | Distribution | server_role | OK | Changed | Failed | Unreachable | Skipped |
|-------|--------|--------------|-------------|---:|--------:|-------:|------------:|--------:|
| db01 | FSACCloud | Ubuntu | Non applicable | 2 | 0 | 0 | 0 | 1 |
| s301 | FSACCloud | Ubuntu | Non applicable | 2 | 0 | 0 | 0 | 1 |
| web01 | FSACCloud | Ubuntu | web | 3 | 0 | 0 | 0 | 0 |

Les trois cibles affichent FSACCloud : Ubuntu.

La variable spécifique à web01 est correctement chargée.
La tâche correspondante est ignorée sur les autres cibles.

### Questions de compréhension

**Quelle est la différence entre une variable et un fact ?**

Une variable est une donnée définie pour paramétrer une
configuration. Un fact est une information collectée
par Ansible sur une machine cible, comme sa distribution,
sa mémoire ou son adresse IP.

**Pourquoi externaliser les variables ?**

L'externalisation facilite la maintenance, évite les
répétitions et permet de réutiliser les playbooks sans
modifier directement leurs tâches.

### Livrables

- playbooks/facts.yml
- inventory/group_vars/all/main.yml
- inventory/host_vars/web01.yml
- Captures de validation E05-01 à E05-03.


## Exercice 6 — Conditions et boucles

### Objectif

Adapter les tâches au système d'exploitation et
automatiser les opérations répétitives.

### Manipulation guidée

Le playbook multiplatform.yml utilise les facts
et les conditions when pour adapter les tâches :

- APT pour les distributions de la famille Debian.
- DNF pour les distributions de la famille RedHat.
- Création du répertoire défini par project_directory.
- Création des utilisateurs à l'aide de loop.

La liste des utilisateurs est externalisée dans
inventory/group_vars/all/users.yml.

### Travail en autonomie

Le playbook loops.yml utilise des boucles pour :

- Installer les paquets git, curl et vim.
- Créer les groupes bd2c et developers.
- Créer les utilisateurs dev01, dev02 et admin01.

### Vérification et résultats

| Cible | Playbook | OK | Changed | Skipped | Failed | Unreachable |
|-------|----------|---:|--------:|--------:|-------:|------------:|
| web01 | multiplatform | 5 | 2 | 1 | 0 | 0 |
| db01 | multiplatform | 5 | 2 | 1 | 0 | 0 |
| s301 | multiplatform | 5 | 2 | 1 | 0 | 0 |
| web01 | loops | 4 | 1 | 0 | 0 | 0 |
| db01 | loops | 4 | 1 | 0 | 0 | 0 |
| s301 | loops | 4 | 1 | 0 | 0 | 0 |

Les vérifications getent passwd et getent group
confirment la présence des utilisateurs et des groupes.

La tâche APT est exécutée sur les trois cibles.
La tâche DNF est ignorée car toutes utilisent Ubuntu.

La branche RedHat est conservée dans le playbook,
mais son exécution réelle n'a pas été testée.

### Questions de compréhension

**Pourquoi utiliser when ?**

When permet d'exécuter une tâche uniquement lorsqu'une
condition est satisfaite, notamment pour adapter une
configuration au système d'exploitation.

**Que représente item ?**

Item représente l'élément courant parcouru par loop.
Il peut contenir une valeur simple ou un dictionnaire
avec plusieurs attributs.

### Livrables

- playbooks/multiplatform.yml
- playbooks/loops.yml
- inventory/group_vars/all/users.yml
- Capture E06_Validation_Conditions_Boucles.png.
