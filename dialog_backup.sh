#!/bin/bash


run_full_backup() {
	local src=$1
	local base_dest=$2
	local timestamp=$(date +"%Y%m%d_%H%M%S")
	local dest_dir="$base_dest/full_backup_$timestamp"

	mkdir -p "$dest_dir"

	if rsync -avh --delete --progress "$src" "$dest_dir"; then
		dialog --msgbox "Pełny backup zakończony sukcesem" 8 40
	else
		dialog --msgbox "Pełny backup zakończony niepowodzeniem" 8 40
		return 1
	fi
}

run_incremental_backup() {
	local src=$1
	local base_dest=$2
	local timestamp=$(date +"%Y%m%d_%H%M%S")
	local incremental_dest_dir="$base_dest/incremental_backup_$timestamp"
	local latest_backup=$(find "$base_dest" -maxdepth 1 -type d -name "full_backup_*" -o \
		-name "incremental_backup_*" 2>/dev/null |sort -r | head -n 1)

	if [ -z "$latest_backup" ]; then
		dialog --msgbox "Nie znaleziono poprzedniego pełnego lub przyrostowego backup'u. Robię pełny backup" 8 40
		run_full_backup "$src" "$base_dest"
		return 0
	fi

	mkdir -p "$incremental_dest_dir"
	if rsync -avh --progress --link-dest="$latest_backup" "$src" "$incremental_dest_dir"; then
		dialog --msgbox "Backup przyrostowy zakończony pomyślnie" 8 40
	else
		dialog --msgbox "Backup przyrostowy zakończony niepowodzeniem" 8 40
		return 1
	fi
}

run_differential_backup() {
	local src=$1
	local base_dest=$2
	local timestamp=$(date +"%Y%m%d_%H%M%S")
	local differential_dest_dir="$base_dest/differential_backup_$timestamp"
	local latest_full_backup=$(find "$base_dest" -maxdepth 1 -type d \
		-name "full_backup_*" 2>/dev/null | sort -r | head -n 1)

	if [ -z "$latest_full_backup" ]; then
		dialog --msgbox "Nie znaleziono poprzedniego pełnego backup'u. Robię pełny backup" 8 40
		run_full_backup "$src" "$base_dest"
		return 0
	fi

	mkdir -p "$differential_dest_dir"
	if rsync -avh --progress --compare-dest="$latest_full_backup" "$src" "$differential_dest_dir"; then
		dialog --msgbox "Backup różnicowy zakończony poprawnie" 8 40
	else
		dialog --msgbox "Backup różnicowy zakończony niepoprawnie" 8 40
		return 1
	fi
}

end_work() {
	dialog --msgbox "Skończyłeś/aś korzystać z programu" 8 40
	clear
	exit 0
}


while true; do
	dialog --yesno "Czy chcesz wykonać backup?" 8 40
	if [ $? -ne 0 ]; then
		clear
		end_work
	fi

	src=$(dialog --stdout --inputbox "Podaj ścieżkę pliku źródłowego:" 8 40)
	if [ -z "$src" ]; then
		end_work
	fi

	dest=$(dialog --stdout --inputbox "Podaj ścieżkę docelową:" 8 40)
	if [ -z "$dest" ]; then
		end_work
	fi

	choice=$(dialog --stdout --menu "Wybierz rodzaj backup'u:" 15 40 4 \
		1 "Pełny" \
		2 "Przyrostowy" \
		3 "Różnicowy" )

	case "$choice" in
		1)
			run_full_backup "$src" "$dest"
			;;
		2)
			run_incremental_backup "$src" "$dest"
			;;
		3)
			run_differential_backup "$src" "$dest"
			;;
		*)
			dialog --stdout --msgbox "AJAJAJ. Niepoprawny wybór" 8 40
			;;
	esac
done
