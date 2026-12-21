
java 17.0.11 2024-04-16 LTS
Java(TM) SE Runtime Environment (build 17.0.11+7-LTS-207)
Java HotSpot(TM) 64-Bit Server VM (build 17.0.11+7-LTS-207, mixed mode, sharing)
java is aliased to `_exec_cyg_or_win_binary java java'
/cygdrive/c/pgm/java/jdk-17.0.11/bin/java

sous windows :
/c/pgm/java/jdk-17.0.11/bin/java
ou bien 
c:/pgm/java/jdk-17.0.11/bin/java


---------------------------------------
maven :
/c/pgm/apache-maven-3.9.9/bin/mvn
ou bien 
c:\pgm\apache-maven-3.9.9\bin\mvn
--------------------------------------
node : 
/c/pgm/nvm/v22.12.0
ou bien 
c:\pgm\nvm\v22.12.0
-------------------------------------

règle tests sans impact (obligatoire) :
tester avec un autre serveur (PORT=8081) et une autre base (H2 mémoire ou fichier dédié),
ainsi que des répertoires storage/export/backup/logs dédiés, afin de ne jamais impacter
le serveur de travail de l'utilisateur ni verrouiller sa base (./data/soc360).

règle IHM / ids HTML (obligatoire) :
toujours ajouter un id aux elements visibles de l'ihm pour les nouveaux elements.
si l'element est un label traduit, alors id = cle de traduction (ex. id="Missions.missions").
ne jamais dupliquer un id dans une meme page : suffixer au besoin (cle.input, cle.2, cle.value).
pour un element non traduit, utiliser un id descriptif prefixe par la page (ex. Missions.activeCount).

règle tests (obligatoire) :
à chaque fois que vous ajoutez un nouveau service ou une règle, ajouter ses tests unitaires
et les exécuter. à chaque fois que vous modifiez un service ou une règle, mettre à jour ses
tests unitaires et les exécuter.

command : /todo :

lire un par un les fichiers soc360-doc/01_TODO_* (chaque tache peut se terminer par go).
Pour chaque fichier 01_TODO_* :
  - executer les taches de ce fichier ;
  - implementer ses tests unitaires et les executer. si erreurs, corriger.
  - archiver le contenu du fichier dans le bon fichier soc360-doc/02_DONE_<annee>_<MM>.txt
    avec la date du jour complete yyyy-mm-dd HH:MM:SS ;
  - NE PAS vider le fichier 01_TODO_* : apres archivage, supprimer le fichier 01_TODO_*
    execute (le fichier traite est archive puis supprime, jamais vide).
--------------------
command : /errback :

lire le fichier run.log du backend 
corriger l'erreur

---------------------

commande /errfront

lire le fichier ERROR.txt
corriger l'erreur
---------------------

commande /testback

executer les tests du projet backend 
si erreur, corriger 

-----------------------------

commande /testfront

executer les tests du projet frontend (soc360-front-react)
si erreur, corriger

-----------------------------

les repos : 

soc360-doc : docs, todo, ... 
soc360-back-java : projet backend java 
soc360-front-react : projet front 
soc360-front-react-prod : projet front prod 
---------------------------------------------

autorisation :
ne pas demander de confirmation pour travailler sur les projets en cours ni sur c:\tmp
afin de ne pas bloquer et ne pas perdre de temps.
autoriser automatiquement l'acces sur C:\Users\mza\Documents\home\github\eisi\*
sans demander de confirmation.
ne jamais committer : c'est l'utilisateur qui commite lui-même.
