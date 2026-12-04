# playbook-vps

TP de Cloud Computing : initialiser une VM Azure (Ubuntu) avec Ansible.

Le playbook sécurise la VM, installe Docker et y déploie un jeu 2048 accessible sur le port 8081.

## Ce qui est installé

| Composant | Rôle | Configuration |
|---|---|---|
| fail2ban | Bannit les IP qui échouent trop souvent en SSH | Activé au démarrage |
| ufw | Pare-feu | Entrant refusé sauf SSH (22/tcp), sortant autorisé |
| Docker | Moteur de conteneurs | Dépôt officiel Docker, plugins buildx et compose, utilisateur ajouté au groupe `docker` |
| 2048 | Jeu web de démonstration | Image `riyangarma33/2048:nginx`, port 8081, redémarrage automatique |

## Fichiers

- [init.yaml](init.yaml) : le playbook Ansible, à lancer depuis votre machine.
- [init.sh](init.sh) : le même déploiement en script bash, à lancer directement sur la VM.

## Prérequis

- Une VM Azure sous Ubuntu, joignable en SSH (par défaut l'utilisateur est `azureuser`).
- Ansible sur votre machine (pas sur la VM) :

  ```bash
  sudo apt install ansible
  # ou : pipx install ansible
  ```

  Le paquet `ansible` inclut les collections `community.general` (ufw) et `community.docker` utilisées par le playbook. Avec `ansible-core` seul, il faut les ajouter :

  ```bash
  ansible-galaxy collection install community.general community.docker
  ```

## Lancer le playbook

```bash
ansible-playbook -i <IP_DE_LA_VM>, -u azureuser --private-key ~/.ssh/<cle>.pem init.yaml
```

- La virgule après l'IP est obligatoire : elle indique à Ansible qu'il s'agit d'une liste d'hôtes et non d'un fichier d'inventaire.
- `--private-key` est inutile si votre clé SSH par défaut (`~/.ssh/id_rsa`, `~/.ssh/id_ed25519`) est déjà autorisée sur la VM.
- Ajoutez `-K` si sudo demande un mot de passe sur la VM.
- Pour voir ce qui serait modifié sans rien changer : ajoutez `--check --diff`.

Le playbook peut être relancé sans risque : seules les tâches nécessaires sont refaites.

### Avec un fichier d'inventaire

Pour plusieurs VM, créez un fichier `inventory.ini` :

```ini
[vps]
20.0.0.1 ansible_user=azureuser
20.0.0.2 ansible_user=azureuser

[vps:vars]
ansible_ssh_private_key_file=~/.ssh/<cle>.pem
```

puis :

```bash
ansible-playbook -i inventory.ini init.yaml
```

## Alternative : le script bash

Sans Ansible, on peut lancer [init.sh](init.sh) directement sur la VM :

```bash
ssh azureuser@<IP_DE_LA_VM> 'bash -s' < init.sh
```

## Accéder au jeu 2048

Sur Azure, le trafic entrant est aussi filtré par le groupe de sécurité réseau (NSG) de la VM. Il faut y ouvrir le port 8081 :

```bash
az vm open-port --resource-group <groupe_de_ressources> --name <nom_de_la_vm> --port 8081
```

(ou depuis le portail : VM > Réseau > Ajouter une règle de port d'entrée.)

Le jeu est ensuite disponible sur `http://<IP_DE_LA_VM>:8081`.

## Vérifier le déploiement

```bash
ssh azureuser@<IP_DE_LA_VM> 'systemctl is-active fail2ban; sudo ufw status; sudo docker ps'
```

On doit voir `active` pour fail2ban, les règles ufw avec `22/tcp ALLOW`, et le conteneur `2048` en cours d'exécution.

## Points d'attention

- **Docker contourne ufw.** Docker écrit ses propres règles iptables : le port 8081 est joignable même si ufw n'autorise que le port 22. Sur Azure, c'est le NSG qui décide réellement si le port est ouvert depuis Internet.
- **Groupe `docker`.** L'ajout de l'utilisateur au groupe `docker` ne prend effet qu'à la prochaine connexion SSH. D'ici là, il faut utiliser `sudo docker`.
- **Ubuntu uniquement.** Le dépôt Docker configuré est celui d'Ubuntu. Pour une VM Debian, remplacer `linux/ubuntu` par `linux/debian` dans [init.yaml](init.yaml) et [init.sh](init.sh).
- **Ne pas se couper l'accès SSH.** ufw est activé après l'ouverture du port 22. Si vous changez le port SSH de la VM, modifiez la règle ufw en conséquence avant de relancer.
