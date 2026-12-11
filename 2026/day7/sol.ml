module StringMap = Map.Make(String)
module StringSet = Set.Make(String)

type locationInfo = Literal of int * int | Offset of int * int * string | Between of string * string | Extension of string * string

let location_info_to_string loc loc_info =
  let loc_info_string = match loc_info with
    | Literal (x,y) -> "at " ^ string_of_int x ^ ", " ^ string_of_int y
    | Offset (x,y, loc) -> "offset from \"" ^ loc ^ "\" by " ^ string_of_int x ^ ", " ^ string_of_int y
    | Between (loc1, loc2) -> "between \"" ^ loc1 ^ "\" and \"" ^ loc2 ^ "\""
    | Extension (loc1, loc2) -> "extend from \"" ^ loc1 ^ "\" to past \"" ^ loc2 ^ "\""
in loc ^ ": " ^ loc_info_string

let print_loc_info_map all_location_info =
  StringMap.iter (fun loc loc_info -> List.iter (fun loc_info -> print_endline @@ location_info_to_string loc loc_info) loc_info) all_location_info

let find_location loc all_location_info =
  print_loc_info_map all_location_info;
  let rec get_coords loc visited determined_locations =
    (* print_endline loc; *)
    (* (if true then (print_string "visited: "; StringSet.iter (fun x -> Printf.printf "%s, " x) visited; print_endline "")); *)
    (* (if true then (print_string "determined: "; StringMap.iter (fun x  coords -> Printf.printf "%s, " x) determined_locations; print_endline "")); *)
    match StringMap.find_opt loc determined_locations with
    | Some (Some found_loc) -> (Some found_loc, determined_locations)
    | Some (None) -> (None, determined_locations)
    | None ->
    if StringSet.mem loc visited then (None, determined_locations) else begin
    match StringMap.find_opt loc all_location_info with
    | None -> (None, determined_locations)
    | Some loc_info_list ->
      let updated_visited = StringSet.add loc visited in
      let rec iter_loc_info remaining_loc_info determined_locations =
        match remaining_loc_info with
        | [] -> (None, determined_locations)
        | loc_info :: rest -> 
          print_endline @@ location_info_to_string loc loc_info; 
          let (result_with_current_loc_info, determined_locations_after_investigating_loc_info) =
          match loc_info with
          | Literal (x,y) -> (Some (x, y), determined_locations)
          | Offset (x,y, offset_loc) -> 
            let (offset_loc_coords, determined_locations) = get_coords offset_loc updated_visited determined_locations in 
            (match offset_loc_coords with
            | Some (x2, y2) -> (Some (x + x2, y + y2), StringMap.add offset_loc (Some (x2, y2)) determined_locations)
            | None -> None, StringMap.add offset_loc None determined_locations)
          | Between (loc1, loc2) -> 
            let (loc1_coords, determined_locations) = get_coords loc1 updated_visited determined_locations in
            let determined_locations = match loc1_coords with
              | Some (x1, y1) ->  StringMap.add loc1 (Some (x1, y1)) determined_locations
              | None -> StringMap.add loc1 None determined_locations
            in
            let (loc2_coords, determined_locations) = get_coords loc2 updated_visited determined_locations in 
            let determined_locations = match loc2_coords with
              | Some (x2, y2) ->  StringMap.add loc2 (Some (x2, y2)) determined_locations
              | None -> StringMap.add loc2 None determined_locations
            in
            (match (loc1_coords, loc2_coords) with
            | Some (x1, y1), Some (x2, y2)-> (Some ((x1 + x2)/2, (y1 + y2)/2), determined_locations)
            | _ -> None, determined_locations)
          | Extension (loc1, loc2) -> 
            let (loc1_coords, determined_locations) = get_coords loc1 updated_visited determined_locations in
            let determined_locations = match loc1_coords with
              | Some (x1, y1) ->  StringMap.add loc1 (Some (x1, y1)) determined_locations
              | None -> StringMap.add loc1 None determined_locations
            in
            let (loc2_coords, determined_locations) = get_coords loc2 updated_visited determined_locations in 
            let determined_locations = match loc2_coords with
              | Some (x2, y2) ->  StringMap.add loc2 (Some (x2, y2)) determined_locations
              | None -> StringMap.add loc2 None determined_locations
            in (match (loc1_coords, loc2_coords) with
              | Some (x1, y1), Some (x2, y2) -> Some (x1 + (x2 - x1)*2, y1 + (y2 - y1)*2), determined_locations
              | _ -> None, determined_locations)
          in match result_with_current_loc_info with
          | None -> iter_loc_info rest determined_locations_after_investigating_loc_info
          | Some result -> 
            (* let (x,y) = result in Printf.printf "Found location of %s: (%i, %i)\n" loc x y;  *)
            Some result, determined_locations_after_investigating_loc_info
        in iter_loc_info loc_info_list determined_locations
      end
  in 
  let coords, _ = get_coords loc (StringSet.empty) (StringMap.empty) in
  let (x,y) = Option.get coords in
  string_of_int x ^ "," ^ string_of_int y

let part1 = find_location "SHOVEL"
let part2 = find_location "PF"

let parse_location_info line map = 
  let first_space_idx = String.index line ' ' in
  let location_name = String.sub line 0 first_space_idx in
  let loc_info = 
  if String.sub line (first_space_idx + 1 + String.length "is ") 2 = "at" then
    let coords_section_idx = first_space_idx + String.length " is at " in
    let comma_idx = String.index_from line coords_section_idx ',' in
    Literal (String.sub line coords_section_idx (comma_idx - coords_section_idx) |> int_of_string, String.sub line (comma_idx + 1) (String.length line - (comma_idx + 1)) |> int_of_string)
  else if String.sub line (first_space_idx + 1 + String.length "is ") 7 = "between" then
    let names_section_idx = first_space_idx + String.length " is between " in
    let first_space_names_section_idx = String.index_from line names_section_idx ' ' in
    let second_name_index = first_space_names_section_idx + String.length " and " in
    Between (String.sub line names_section_idx (first_space_names_section_idx - names_section_idx), String.sub line second_name_index (String.length line - second_name_index))
  else
    let nums_start_index = first_space_idx + String.length " is " in
    let after_nums_index = String.index_from line nums_start_index ' ' in
    let location_name_idx = 1 + String.rindex line ' ' in
    let comma_idx = String.index_from line nums_start_index ',' in
    Offset (String.sub line nums_start_index (comma_idx - nums_start_index) |> int_of_string, 
            String.sub line (comma_idx + 1) (after_nums_index - (comma_idx + 1)) |> int_of_string, 
            String.sub line location_name_idx (String.length line - location_name_idx))
  in (location_name, loc_info)
  
let add_loc_info_to_map loc loc_info map =
  StringMap.update loc (fun list -> 
    match list with
    | Some list -> Some (loc_info :: list)
    | None -> Some [loc_info] 
  ) map

let add_location_info_to_map line map = 
  let location_name, directly_parsed_loc_info = parse_location_info line map in
  match directly_parsed_loc_info with
  | Literal _ -> add_loc_info_to_map location_name directly_parsed_loc_info map
  | Between (first_loc, second_loc) -> let map2 = add_loc_info_to_map location_name directly_parsed_loc_info map in
    add_loc_info_to_map second_loc (Extension (first_loc, location_name)) (add_loc_info_to_map first_loc (Extension (second_loc, location_name)) map2)
  | Offset (x, y, offset_from_name) -> add_loc_info_to_map offset_from_name (Offset (-x, -y, location_name)) (add_loc_info_to_map location_name directly_parsed_loc_info map)
  | Extension _ -> assert false
  

let () =
  let rec read location_info_map ic  = 
    match In_channel.input_line ic with
    | None -> location_info_map
    | Some line -> read (add_location_info_to_map line location_info_map) ic
    in
  let initial_map = StringMap.empty in
  let location_info_map = In_channel.with_open_text "input.txt" (read initial_map) in
  Printf.printf "Part 1: %s\n" (part1 location_info_map);
  Printf.printf "Part 2: %s\n" (part2 location_info_map)