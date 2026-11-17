# TP 4 – Kubernetes : cluster kind, Deployment, Service, rolling update

## Environnement
- Windows + WSL2 (Ubuntu), Docker Desktop (intégration WSL activée)
- kind v0.30.0 (nœuds `kindest/node:v1.34.0`), kubectl v1.36.1, Helm v3.22.1
- RAM : 7,6 Go disponibles dans WSL

**Problème rencontré :** la création du cluster échouait (`container ... is not running`).
Les logs des nœuds (`docker logs tp-k8s-worker`) montraient `detected cgroup v1`, et `docker info`
indiquait `Cgroup Version: 1` sans contrôleur mémoire. Kubernetes 1.34 ne démarre pas dans ces conditions.
Solution : forcer cgroup v2 dans `C:\Users\<user>\.wslconfig` :

```ini
[wsl2]
kernelCommandLine = cgroup_no_v1=all systemd.unified_cgroup_hierarchy=1
```
puis `wsl --shutdown` et redémarrage de Docker Desktop → `Cgroup Version: 2`, le cluster démarre.

## Fichiers
- `kind-config.yaml` : 1 control-plane + 2 workers, port 30080 exposé sur l'hôte
- `pod.yaml` : Pod nginx généré avec `--dry-run=client -o yaml`
- `whoami.yaml` : Deployment (3 replicas, `traefik/whoami`) + Service NodePort 30080
- `rollout-history.txt` : sortie de `kubectl rollout history deployment/whoami`

## Résultats principaux

**Partie A** – 3 nœuds `Ready` (`tp-k8s-control-plane`, `tp-k8s-worker`, `tp-k8s-worker2`), chacun étant
un conteneur Docker visible avec `docker ps`.

**Partie B** – Le Pod `web` (nginx:1.27) est planifié sur `tp-k8s-worker`, accessible via
`kubectl port-forward pod/web 8080:80` (page « Welcome to nginx! »). Après `kubectl delete pod web`,
`kubectl get pods` renvoie `No resources found` : le Pod n'est pas recréé.

**Partie C** – `curl localhost:30080` répond avec un `Hostname` différent selon les requêtes
(`whoami-7f79d7c979-h5p8h`, `-cdxrn`, `-t62wt`…). La suppression de `whoami-7f79d7c979-hvn56`
entraîne immédiatement la création de `whoami-7f79d7c979-h5p8h`. Le scale à 6 répartit les Pods
sur les deux workers.

**Partie D** – Historique final :
```
REVISION  CHANGE-CAUSE
1         <none>
3         <none>
4         <none>
```
ReplicaSets à la fin :
```
NAME                DESIRED   CURRENT   READY
whoami-69484d8946   0         0         0      # v9.99 (image cassée)
whoami-6f576c6c5d   6         6         6      # v1.11 (actif)
whoami-7f79d7c979   0         0         0      # v1.10 (initial)
```

---

## Questions

### 1. Rôle de chaque Pod de `kube-system`
| Pod | Rôle |
|---|---|
| **etcd** | Base de données clé-valeur distribuée qui stocke tout l'état du cluster (objets, configuration). Seul composant avec état du control plane. |
| **kube-apiserver** | Point d'entrée unique du cluster : expose l'API REST, authentifie et valide les requêtes (kubectl, composants internes), et est le seul à lire/écrire dans etcd. |
| **kube-scheduler** | Choisit le nœud sur lequel chaque nouveau Pod sera exécuté (ressources disponibles, contraintes, affinités…). Ex. : `default-scheduler` a placé `web` sur `tp-k8s-worker`. |
| **kube-controller-manager** | Exécute les boucles de contrôle (Deployment, ReplicaSet, Node, EndpointSlice…) qui comparent l'état réel à l'état désiré et corrigent les écarts. |
| **kube-proxy** (1 par nœud, DaemonSet) | Programme les règles réseau (iptables/nftables) sur chaque nœud pour que l'IP virtuelle d'un Service et les NodePorts redirigent vers les Pods. |
| **CoreDNS** (2 replicas) | Serveur DNS interne du cluster (Service `kube-dns`, IP `10.96.0.10`) : résout les noms comme `whoami.default.svc.cluster.local`. |
| **kindnet** (1 par nœud, DaemonSet) | Plugin réseau CNI fourni par kind : attribue les IP des Pods (10.244.x.x) et assure le routage entre Pods de nœuds différents. |

### 2. Pourquoi le Pod `web` n'est-il pas recréé, alors que ceux du Deployment le sont ?
Le Pod `web` a été créé directement (`kubectl run`) : c'est un **Pod « nu », sans contrôleur propriétaire**.
Une fois supprimé, aucun objet ne demande qu'il existe, donc rien ne le recrée. Le `restartPolicy: Always`
de `pod.yaml` ne concerne que le redémarrage du **conteneur** à l'intérieur d'un Pod existant (par le kubelet),
pas la recréation du Pod.

Les Pods `whoami`, eux, appartiennent à un **ReplicaSet** (lui-même géré par le Deployment). Le contrôleur
ReplicaSet compare en permanence le nombre de Pods qui correspondent au sélecteur `app=whoami` avec `replicas`.
Quand on a supprimé `whoami-7f79d7c979-hvn56`, il n'y en avait plus que 5 au lieu de 6, donc il a créé
`whoami-7f79d7c979-h5p8h` (AGE 9s) : c'est l'**auto-réparation**.

### 3. Relation Deployment / ReplicaSet / Pod – combien de ReplicaSets à la fin ?
- Le **Deployment** décrit l'état désiré (image, nombre de replicas, stratégie de mise à jour) et gère les versions.
- Pour chaque version du template de Pod, il crée un **ReplicaSet** (nom suffixé par le `pod-template-hash`).
- Le **ReplicaSet** maintient le nombre voulu de **Pods** identiques.

Deployment → ReplicaSet(s) → Pods (relation de propriété via `ownerReferences`).

**À la fin, il y a 3 ReplicaSets**, un par template d'image utilisé :
- `whoami-7f79d7c979` → v1.10 (révision 1), à 0
- `whoami-69484d8946` → v9.99 (révision 3), à 0
- `whoami-6f576c6c5d` → v1.11 (révision 2, devenue 4 après le `rollout undo`), à 6

Lors d'une mise à jour, le Deployment ne supprime pas l'ancien ReplicaSet : il le ramène à 0 replica et le garde
pour pouvoir faire un **rollback** (dans la limite de `revisionHistoryLimit`, 10 par défaut). Le `rollout undo`
n'a pas créé de 4ᵉ ReplicaSet : il a remis à l'échelle celui de la v1.11, d'où la disparition de la révision 2
au profit de la 4.

### 4. Comment le Service trouve-t-il ses Pods ?
Par **labels** : le Service a un `selector: app: whoami`. Le contrôleur EndpointSlice (dans
kube-controller-manager) surveille les Pods portant ce label et **prêts** (`Ready: true`), et écrit leurs IP
dans un objet **EndpointSlice** lié au Service (label `kubernetes.io/service-name=whoami`) :

```
$ kubectl get endpointslices
NAME           ADDRESSTYPE   PORTS   ENDPOINTS
whoami-vfqnq   IPv4          80      10.244.3.7,10.244.1.6,10.244.3.8 + 3 more...
```
`kubectl describe endpointslice` montre pour chaque adresse le Pod cible, par exemple
`10.244.3.7 → Pod/whoami-6f576c6c5d-mzhzc` (tp-k8s-worker) et `10.244.1.11 → Pod/whoami-6f576c6c5d-p6rj6`
(tp-k8s-worker2).

kube-proxy lit ces EndpointSlices et programme sur chaque nœud les règles qui envoient le trafic arrivant sur
la ClusterIP `10.96.66.136:80` ou sur le NodePort `30080` vers l'une de ces IP de Pods. La liste est mise à jour
automatiquement quand des Pods sont créés, supprimés ou cessent d'être prêts.

### 5. Pendant l'image cassée, l'application est-elle restée disponible ?
**Oui.** La boucle `curl` du second terminal a continué à recevoir des réponses (`Hostname: whoami-6f576c6c5d-…`)
pendant toute la durée de la panne.

Explication : la stratégie par défaut est `RollingUpdate` avec `maxUnavailable: 25%` et `maxSurge: 25%`.
Pour 6 replicas :
- `maxUnavailable` = 25 % × 6 = 1,5 → arrondi **vers le bas** = **1** : au plus 1 Pod indisponible, donc au moins 5 Pods prêts en permanence ;
- `maxSurge` = 1,5 → arrondi **vers le haut** = **2** : au plus 6 + 2 = 8 Pods au total.

Observation pendant la panne :
```
whoami-69484d8946   DESIRED 3   READY 0   # v9.99 → ErrImagePull / ImagePullBackOff
whoami-6f576c6c5d   DESIRED 5   READY 5   # v1.11 → Running
```
Kubernetes a créé les nouveaux Pods v9.99 et n'a arrêté qu'**un seul** ancien Pod (6 → 5, limite de
`maxUnavailable`), soit 8 Pods au total (limite de `maxSurge`). Comme les nouveaux Pods ne deviennent jamais
`Ready`, le Deployment ne supprime plus aucun ancien Pod : le rollout reste **bloqué**. Les Pods cassés ne sont pas
`Ready`, donc ils ne sont pas dans l'EndpointSlice et ne reçoivent aucun trafic. Les 5 Pods v1.11 continuent de
servir les requêtes. Après `kubectl rollout undo`, le ReplicaSet v1.11 est remonté à 6 et le ReplicaSet v9.99
est descendu à 0.

(Remarque : `rollout undo` affiche un avertissement car l'annotation `last-applied-configuration` de
`kubectl apply` n'est pas mise à jour ; en production on corrigerait plutôt `whoami.yaml` puis `kubectl apply`.)

---

## Défi : DNS du Service
Depuis un Pod temporaire `kubectl run test --rm -it --image=busybox:1.36 -- sh` :

```
/ # nslookup whoami.default.svc.cluster.local
Server:    10.96.0.10
Name:      whoami.default.svc.cluster.local
Address:   10.96.66.136

/ # wget -qO- whoami.default.svc.cluster.local
Hostname: whoami-6f576c6c5d-mzhzc
...
/ # wget -qO- whoami
Hostname: whoami-6f576c6c5d-qxgtv

/ # cat /etc/resolv.conf
search default.svc.cluster.local svc.cluster.local cluster.local
nameserver 10.96.0.10
options ndots:5
```

Décomposition de `whoami.default.svc.cluster.local` :
| Partie | Signification |
|---|---|
| `whoami` | nom du **Service** |
| `default` | **namespace** du Service |
| `svc` | type d'enregistrement : il s'agit d'un **Service** (et non d'un Pod) |
| `cluster.local` | **domaine du cluster** (valeur par défaut) |

Le nom est résolu par **CoreDNS** (`10.96.0.10`, Service `kube-dns`) en la **ClusterIP** du Service
(`10.96.66.136`), et non en l'IP d'un Pod. kube-proxy répartit ensuite les connexions vers les Pods
(`Hostname` différent d'une requête à l'autre). Le nom court `whoami` fonctionne aussi grâce à la liste
`search` du fichier `/etc/resolv.conf` : le résolveur essaie automatiquement `whoami.default.svc.cluster.local`.
