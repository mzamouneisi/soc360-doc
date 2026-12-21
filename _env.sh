DIR_SOC360_EISI_GITHUB=~/github/eisi/soc360
DIR_SOC360_EISI_BITBUCKET=~/bitbucket/soc360
DIR_SOC360_MZA_GITHUB=~/github/mza/soc360

DIR_SOC360=$DIR_SOC360_EISI_GITHUB

proj_back=$DIR_SOC360/soc360-back-java
proj_front=$DIR_SOC360/soc360-front-react


function getProjsSoc360Dev() {
	echo "soc360-doc soc360-front-react soc360-back-java"
}

# Renvoie 0 si le dépôt a des changements locaux (fichiers) ou des commits non poussés.
# core.fileMode=false ignore les changements de mode seuls (bruit Windows).
function soc360_proj_modified() {
	local dir="$1"
	[ -d "$dir/.git" ] || return 1
	( cd "$dir" || return 1
		if [ -n "$(git -c core.fileMode=false status --porcelain 2>/dev/null)" ]; then
			exit 0
		fi
		if git rev-parse --abbrev-ref --symbolic-full-name '@{u}' >/dev/null 2>&1 \
			&& [ -n "$(git log --oneline '@{u}..HEAD' 2>/dev/null)" ]; then
			exit 0
		fi
		exit 1
	)
}

# Replie une liste de projets (chaîne) : supprime les espaces superflus sans xargs.
function soc360_trim() {
	local s="$*"
	s="${s#"${s%%[![:space:]]*}"}"
	s="${s%"${s##*[![:space:]]}"}"
	echo "$s"
}

# Liste (séparée par des espaces) des projets soc360 réellement modifiés.
function getProjsSoc360Modified() {
	local modified=""
	for p in $(getProjsSoc360Dev); do
		if [ -d "$DIR_SOC360/$p" ] && soc360_proj_modified "$DIR_SOC360/$p"; then
			modified="$modified $p"
		fi
	done
	soc360_trim "$modified"
}

# Projets pour le déploiement/miroirs : ceux réellement sauvegardés si
# save_projs_soc360 a tourné, sinon les projets modifiés.
function getProjsSoc360Saved() {
	if [ "${SOC360_SAVE_RAN:-}" = "1" ]; then
		echo "${SOC360_SAVED_PROJS:-}"
	else
		getProjsSoc360Modified
	fi
}

# Sauvegarde (commit + push) : le test « modifié » est fait JUSTE AVANT le commit,
# après `git add`. Seuls les dépôts avec de vrais changements sont committés/poussés.
# Le front est toujours modifié (majLastCommitFrontReact met à jour la date du last commit).
function save_projs_soc360(){
	local comment=$1
	shift || true
	local projs="$*"
	[ "$comment" == "" ] && { 
		comment="save $(date_now.sh)" 
		echo "comment is empty, use : $comment
			Ctrl+C pour arreter
		"
		read zz 
	}
	cd $DIR_SOC360 || return 1
	[ -z "$projs" ] && projs=$(getProjsSoc360Dev)

	SOC360_SAVE_RAN=1
	SOC360_SAVED_PROJS=""
	local date_deb=$(date_now.sh)
	for p in $projs; do
		[ -d "$p" ] || {
			echo "
			$p IS NOT DIR !!!
			====================================
			"
			continue
		}
		(
			cd "$p" || exit 1
			pwd
			majLastCommitFrontReact
			git add .
			if git diff --cached --quiet; then
				echo "save_projs_soc360 : aucun changement à committer : $p"
				exit 3
			fi
			git commit -m "$comment" || exit 5
			git push || exit 4
			exit 0
		)
		[ $? -eq 0 ] && SOC360_SAVED_PROJS="$SOC360_SAVED_PROJS $p"
	done
	SOC360_SAVED_PROJS=$(soc360_trim "$SOC360_SAVED_PROJS")
	export SOC360_SAVE_RAN SOC360_SAVED_PROJS

	if [ -z "$SOC360_SAVED_PROJS" ]; then
		echo "save_projs_soc360 : aucun dépôt modifié, rien à sauvegarder."
	else
		echo "save_projs_soc360 : dépôts sauvegardés : $SOC360_SAVED_PROJS"
	fi
	local date_fin=$(date_now.sh)
	echo "
		save_projs_soc360 : ${SOC360_SAVED_PROJS:-<aucun>}
		$date_deb
		$date_fin
	"
}

# Déploie uniquement les projets réellement sauvegardés (ou fournis / modifiés).
function deploy_projs_soc360() {
	cd $DIR_SOC360 || return 1
	local projs="$*"
	[ -z "$projs" ] && projs=$(getProjsSoc360Saved)
	if [ -z "$projs" ]; then
		echo "deploy_projs_soc360 : aucun dépôt sauvegardé/modifié, rien à déployer."
		return 0
	fi
	echo "deploy_projs_soc360 : dépôts à déployer : $projs"
	for p in $projs; do 
		[ -d "$p" ] && {
			cd "$p" || continue
			pwd 
			deploy_proj
			cd - >/dev/null
		} || {
			echo "
			$p IS NOT DIR !!!
			====================================
			"
		}
	done
}


function save_projs_soc360_mza() {
	local comment=$1
	shift || true
	local projs="$*"
	[ "$comment" == "" ] && { 
		comment="save $(date_now.sh)" 
		echo "comment is empty, use : $comment
			Ctrl+C pour arreter
		"
		read zz

	}

	GIT_DIR=~/github/eisi/soc360
	local GIT_DIST=~/github/mza/soc360

	# Mirroir mza : uniquement back + front, et seulement s'ils sont modifiés.
	if [ -z "$projs" ]; then
		projs=$(getProjsSoc360Saved)
	else
		local filtered=""
		for p in $projs; do
			case "$p" in
				soc360-back-java|soc360-front-react) filtered="$filtered $p" ;;
			esac
		done
		projs=$(soc360_trim "$filtered")
	fi
	if [ -z "$projs" ]; then
		log "mza : aucun dépôt back/front sauvegardé/modifié, rien à sauvegarder."
		return 0
	fi

	log "
		copy to mza : $projs
	"

	for p in $projs; do
		[ -d "$GIT_DIR/$p" ] && [ -d "$GIT_DIST/$p" ] || continue
		copy_rsync "$GIT_DIR/$p/" "$GIT_DIST/$p/"
		log "
			commit proj mza : $p ...
		"
		(
			cd "$GIT_DIST/$p" || exit 1
			pwd 
			git add .
			if git diff --cached --quiet; then
				log "mza : aucun changement dans $p."
			else
				git commit -m "$comment" && git push
			fi
		)
	done

	cd $GIT_DIR

}


function save_projs_soc360_bitbucket() {
	local comment=$1
	shift || true
	local projs="$*"
	[ "$comment" == "" ] && { 
		comment="save $(date_now.sh)" 
		echo "comment is empty, use : $comment
			Ctrl+C pour arreter
		"
		read zz

	}

	GIT_DIR=~/github/eisi/soc360
	BITBUCKET_DIR=~/bitbucket/soc360

	# Mirroir bitbucket : uniquement back + front, et seulement s'ils sont modifiés.
	if [ -z "$projs" ]; then
		projs=$(getProjsSoc360Saved)
	else
		local filtered=""
		for p in $projs; do
			case "$p" in
				soc360-back-java|soc360-front-react) filtered="$filtered $p" ;;
			esac
		done
		projs=$(soc360_trim "$filtered")
	fi
	if [ -z "$projs" ]; then
		log "bitbucket : aucun dépôt back/front sauvegardé/modifié, rien à sauvegarder."
		return 0
	fi

	log "
		copy to bitbucket : $projs
	"

	for p in $projs; do
		[ -d "$GIT_DIR/$p" ] && [ -d "$BITBUCKET_DIR/$p" ] || continue
		copy_rsync "$GIT_DIR/$p/" "$BITBUCKET_DIR/$p/"
		log "
			commit proj bitbucket : $p ...
		"
		(
			cd "$BITBUCKET_DIR/$p" || exit 1
			pwd 
			git add .
			if git diff --cached --quiet; then
				log "bitbucket : aucun changement dans $p."
			else
				git commit -m "$comment" && git push
			fi
		)
	done

	cd $GIT_DIR

}

# Lance Docker Desktop s'il n'est pas déjà lancé (appelé par sdsoc360).
function start_docker_desktop_if_needed() {
	if command -v docker.exe >/dev/null 2>&1 && docker.exe info >/dev/null 2>&1; then
		return 0
	fi
	if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
		return 0
	fi
	local process_running=0
	if command -v tasklist.exe >/dev/null 2>&1 && tasklist.exe 2>/dev/null | tr -d '\0' | grep -qi "Docker Desktop.exe"; then
		process_running=1
	fi
	local localAppData=""
	if command -v cygpath >/dev/null 2>&1 && [ -n "${LOCALAPPDATA:-}" ]; then
		localAppData="$(cygpath -u "$LOCALAPPDATA")"
	fi
	local candidates=(
		"${DOCKER_DESKTOP_EXE:-}"
		"c:/Program Files/Docker/Docker/Docker Desktop.exe"
		"C:/Program Files/Docker/Docker/Docker Desktop.exe"
		"/c/Program Files/Docker/Docker/Docker Desktop.exe"
		"/mnt/c/Program Files/Docker/Docker/Docker Desktop.exe"
		"/drives/c/Program Files/Docker/Docker/Docker Desktop.exe"
		"$localAppData/Docker/Docker Desktop.exe"
		"$HOME/AppData/Local/Docker/Docker Desktop.exe"
	)
	local exe=""
	local c
	for c in "${candidates[@]}"; do
		if [ -n "$c" ] && [ -f "$c" ]; then
			exe="$c"
			break
		fi
	done
	if [ -z "$exe" ]; then
		echo "docker-desktop : exécutable introuvable (Docker Desktop.exe)."
		return 1
	fi
	if [ "$process_running" = "1" ]; then
		echo "docker-desktop : processus présent mais daemon non prêt, réveil de Docker Desktop ($exe)..."
	else
		echo "docker-desktop : lancement de Docker Desktop ($exe)..."
	fi
	# Lancement direct en arrière-plan (évite les blocages cmd.exe /c start
	# selon Git Bash / MobaXterm), avec entrée/sorties redirigées.
	nohup "$exe" >/dev/null 2>&1 </dev/null &
	disown 2>/dev/null || true
	return 0
}

function sdsoc360() {

	local date_deb=$(date_now.sh)

	start_docker_desktop_if_needed
	local comment=$*
	[ "$comment" == "" ] && { 
		comment="save $(date_now.sh)" 
		echo "comment is empty, use : $comment
			Ctrl+C pour arreter
		"
		read zz

	}
	# Check « dépôt modifié ? » TOUT AU DÉBUT : seuls les dépôts modifiés sont
	# sauvegardés ET déployés. Un dépôt non modifié n'est ni commité ni déployé.
	local changed=$(getProjsSoc360Modified)
	if [ -z "$changed" ]; then
		echo "sdsoc360 : aucun dépôt modifié, rien à sauvegarder ni déployer."
		return 0
	fi
	echo "sdsoc360 : dépôts modifiés : $changed"

	SOC360_SAVE_RAN=""
	SOC360_SAVED_PROJS=""

	save_projs_soc360 "$comment" $changed
	deploy_projs_soc360 $changed

	echo "
		end minimal of : $0 $* 
		$(date_now.sh)
	"

	save_projs_soc360_bitbucket "$comment" $changed

	save_projs_soc360_mza "$comment" $changed

	local date_fin=$(date_now.sh)

	echo "
		end all 
		$0 $* 
		date_deb : $date_deb
		date_fin : $date_fin
	"
}

function todoSoc360(){
	cd ~/github/eisi/soc360/soc360-doc/
	local i=1
	local isContinue=true
	while $isContinue ; do 
		local f="01_TODO_$(getNumber00 $i)"
		[ -f $f ] && {
			((i++))
		} || {
			echo "
				f : $f
			"
			isContinue=false
			vi $f 
			cat $f
			break;
		}

	done 
}

soc360_start_back() {
  cd $proj_back
  ./run_dev.sh
}

soc360_start_front() {
  cd $proj_front
  ./run_dev.sh
}

cd_proj_tests() {
	cd ~/bitbucket/eisi-tests-fonc-playwright
	ls -al
}

echo "
    soc360_start_back

    soc360_start_front

    cd_soc360
    todoSoc360
    sdsoc360  
    cd_proj_tests

"
