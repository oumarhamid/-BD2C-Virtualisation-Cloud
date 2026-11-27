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
