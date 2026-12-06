module IntMap = Map.Make(Int)

let print_graph graph =
  IntMap.iter (fun key value -> Printf.printf "Node %i has neighbours: " key; List.iter (fun node -> Printf.printf "%i, " node) value; print_newline ()) graph

let get_distances graph source =
  let rec bfs graph nodes_at_same_distance distances depth =
    if IntMap.cardinal distances = IntMap.cardinal graph then distances else
    let rec iter_nodes nodes_at_current_distance nodes_at_next_distance current_distances =
      match nodes_at_current_distance with
      | [] -> nodes_at_next_distance, current_distances
      | node :: rest ->
        let rec iter_neighbours remaining_neighbours nodes_at_next_distance current_distances =
          match remaining_neighbours with
          | [] -> nodes_at_next_distance, current_distances
          | neighbour :: rest ->
            match IntMap.find_opt neighbour current_distances with
            | None -> iter_neighbours rest (neighbour :: nodes_at_next_distance) (IntMap.add neighbour (depth + 1) current_distances)
            | Some dist -> iter_neighbours rest nodes_at_next_distance current_distances
        in 
        let updated_node_list, updated_distances = iter_neighbours (IntMap.find node graph) nodes_at_next_distance current_distances in
        iter_nodes rest updated_node_list updated_distances
    in
    let (new_nodes, new_distances) = iter_nodes nodes_at_same_distance [] distances in
    bfs graph new_nodes new_distances (depth + 1)
  in
  bfs graph [source] (IntMap.add source 0 IntMap.empty) 0

let get_corners graph = IntMap.to_seq graph |> Seq.filter (fun (k,v) -> List.length v == 2) |> Seq.map (fun (k,v) -> k) |> List.of_seq 

let part1 graph =
  let corners = get_corners graph in
  let distances_from_corners = List.map (get_distances graph) corners in
  let min_distances_from_corner = IntMap.to_seq graph |> Seq.map (fun (node, _) -> node, List.fold_left (fun smallest_dist distance_map -> min smallest_dist (IntMap.find node distance_map)) 100000 distances_from_corners)
  in
  let _, middle_node = Seq.fold_left (fun (largest, node_achieving_largest) (node, min_distance) ->
      if largest < min_distance then (min_distance, node) else (largest, node_achieving_largest)
    ) (-1, -1) min_distances_from_corner
  in middle_node

let get_coordinates_from_corner_distances square_size distance_from_top_left distance_from_bottom_left light_id =
  let tl_dist = IntMap.find light_id distance_from_top_left in
  let bl_dist = IntMap.find light_id distance_from_bottom_left in
  ((bl_dist + tl_dist - (square_size - 1))/2, ((square_size - 1) - bl_dist + tl_dist)/2)

let check_corner_selection_validity graph square_size top_left bottom_left =
  (* really we should be passing these distance maps in rather than recalculating them *)
  let distance_from_top_left = get_distances graph top_left in
  let distance_from_bottom_left = get_distances graph bottom_left in
  if IntMap.find bottom_left distance_from_top_left != (square_size - 1) then None else
  let known_positions = [(1, 47, 30); (2, 29, 59); (3, 56, 35)] in
  let offsets_from_expect_coords = List.map (fun (idx, x, y) -> 
    let (expected_x, expected_y) = get_coordinates_from_corner_distances square_size distance_from_top_left distance_from_bottom_left idx in
    (x - expected_x, y - expected_y)
  ) known_positions in
  let first_offset = List.hd offsets_from_expect_coords in
  if List.for_all (fun offset -> offset = first_offset) offsets_from_expect_coords then
    Some (first_offset)
  else None

let part2 graph = 
  let target_id = 2026 in
  let corners = get_corners graph in
  let square_size = int_of_float @@ sqrt @@ float_of_int @@ IntMap.cardinal graph in
  assert (square_size * square_size = IntMap.cardinal graph);
  let rec select_first_corner remaining_corners =
    match remaining_corners with
    | [] -> None
    | first_corner :: rest ->
    let rec select_second_corner remaining_corners =
      match remaining_corners with
      | [] -> None
      | second_corner :: rest -> 
        if second_corner != first_corner then 
          match check_corner_selection_validity graph square_size first_corner second_corner with
          | None -> select_second_corner rest
          | Some offset -> Some ((first_corner, second_corner), offset)
        else 
          select_second_corner rest
    in 
    match select_second_corner corners with
    | None -> select_first_corner rest
    | Some solution -> Some solution
  in 
  match select_first_corner corners with
  | None -> raise (Failure "No corner combo worked")
  | Some ((top_left, bottom_left), (offset_x, offset_y)) ->
    let distance_from_top_left = get_distances graph top_left in
    let distance_from_bottom_left = get_distances graph bottom_left in
    let (x, y) = get_coordinates_from_corner_distances square_size distance_from_top_left distance_from_bottom_left target_id in
    string_of_int (x + offset_x) ^ "," ^ string_of_int (y + offset_y)

let parse_graph ic =
  let add_directional_neighbour graph source dest =
    IntMap.update source (
      fun value -> match value with
      | None -> Some ([dest])
      | Some list -> Some (dest :: list)
    ) graph
  in
  let add_neighbour graph node1 node2 =
    add_directional_neighbour (add_directional_neighbour graph node2 node1) node1 node2
  in

  let add_line_to_graph graph line =
    let hyphen_loc = String.index line '-' in
    let left = String.sub line 0 (hyphen_loc) |> int_of_string in
    let right = List.map int_of_string (String.split_on_char ',' (String.sub line (hyphen_loc + 1) (String.length line - hyphen_loc - 1))) in
    List.fold_left (fun graph node -> add_neighbour graph node left) graph right
  in
  let rec read_lines ic graph =
    match In_channel.input_line ic with
    | None -> graph
    | Some line -> read_lines ic (add_line_to_graph graph line)
  in read_lines ic (IntMap.empty)

let () =
  Printf.printf "Part 1: %i\n" ((In_channel.with_open_text "input.txt" parse_graph) |> part1);
  Printf.printf "Part 2: %s\n" ((In_channel.with_open_text "input.txt" parse_graph) |> part2)