type cell = Wall | Space

type position = {
  x: int;
  y: int;
  edge: (int * int) option (* a direction from the centre of the square *)
}

let directions = [(1, 0); (-1, 0); (0, 1); (0, -1)]

module CharMap = Map.Make(Char)

module type BaseType = sig
  type t
end

module MakePriorityQueue(Type_Var: BaseType) = struct

  type heapNode = Empty | Node of {
    location: Type_Var.t ;
    priority: int;
    left: heapNode;
    right: heapNode;
  }

  let get_position_of_most_significant_bit num = (* 0-indexed *)
    let rec iter curr_num shift_count =
      if curr_num = 1 then shift_count else iter (curr_num lsr 1) (shift_count + 1)
    in iter num 0

  let rec insert heap heap_size priority value = 
    match heap with
    | Empty -> Node {location = value; priority = priority; left = Empty; right = Empty}
    | Node node -> 
      let size_after_insert = heap_size + 1 in
      let relevant_bit_position = (get_position_of_most_significant_bit size_after_insert) - 1 in
      let insert_into_left = size_after_insert land (1 lsl relevant_bit_position) = 0 in
      if insert_into_left then
        let size_of_left = (size_after_insert lxor (3 lsl relevant_bit_position)) - 1 in
        if node.priority > priority then
          Node { location = value; priority = priority; left = insert node.left size_of_left node.priority node.location; right = node.right }
        else
          Node { location = node.location; priority = node.priority; left = insert node.left size_of_left priority value; right = node.right }
      else
        let size_of_right = (size_after_insert lxor (2 lsl relevant_bit_position)) - 1 in
        if node.priority > priority then
          Node { location = value; priority = priority; left = node.left; right = insert node.right size_of_right node.priority node.location }
        else
          Node { location = node.location; priority = node.priority; left = node.left; right = insert node.right size_of_right priority value}

  let rec fix_heap heap =
    match heap with
    | Empty -> Empty
    | Node top_node ->
      match top_node.left with
      | Empty ->  Node top_node 
      | Node left_child_node -> match top_node.right with
        | Empty ->
          if top_node.priority <= left_child_node.priority then heap
          else Node { location = left_child_node.location; priority = left_child_node.priority; left = Node {location = top_node.location; priority = top_node.priority; left = Empty; right = Empty}; right = Empty}
        | Node right_child_node ->
          if top_node.priority <= left_child_node.priority && top_node.priority <= right_child_node.priority then heap
          else if left_child_node.priority <= top_node.priority && left_child_node.priority <= right_child_node.priority then
            Node { location = left_child_node.location; priority = left_child_node.priority; left = fix_heap (Node {location = top_node.location; priority = top_node.priority; left = left_child_node.left; right = left_child_node.right}); right = Node right_child_node}
          else
            Node { location = right_child_node.location; priority = right_child_node.priority; left = Node left_child_node; right = fix_heap (Node {location = top_node.location; priority = top_node.priority; left = right_child_node.left; right = right_child_node.right})}

  let is_empty heap =
    match heap with
    | Empty -> true
    | Node _ -> false
  
  let peek heap =
    match heap with
    | Empty -> raise (Failure "Should not be calling peek with an empty heap")
    | Node node -> (node.location, node.priority)

  let pop heap heap_size =
    if heap_size <= 1 then Empty else
    let rec delete_final_heap_element heap heap_size =
      if heap_size = 1 then heap, Empty else
      match heap with
      | Empty -> assert false
      | Node non_leaf_node ->
        let relevant_bit_position = (get_position_of_most_significant_bit heap_size) - 1 in
        let in_left_subtree = heap_size land (1 lsl relevant_bit_position) = 0 in
        if in_left_subtree then begin
          let size_of_left = heap_size lxor (3 lsl relevant_bit_position) in
          (* Printf.printf "Heap size: %i, Size of left: %i\n" heap_size size_of_left;
          print_endline "left printed:";
          print non_leaf_node.left; *)
          let (final_element, subtree_with_removed) = delete_final_heap_element non_leaf_node.left size_of_left in
          final_element, Node {location = non_leaf_node.location; priority = non_leaf_node.priority; left = subtree_with_removed; right = non_leaf_node.right}
        end else
          let size_of_right = heap_size lxor (2 lsl relevant_bit_position) in
          let (final_element, subtree_with_removed) = delete_final_heap_element non_leaf_node.right size_of_right in
          final_element, Node {location = non_leaf_node.location; priority = non_leaf_node.priority; left = non_leaf_node.left; right = subtree_with_removed}
      in let (final_element, heap_with_removed) = delete_final_heap_element heap heap_size in
      match final_element, heap_with_removed with
      | Node final_element, Node heap_with_removed ->
        let to_heapify = Node {location = final_element.location; priority = final_element.priority; left = heap_with_removed.left; right = heap_with_removed.right} in
        fix_heap to_heapify
      | Empty, _ -> raise (Failure "empty final el")
      | _ -> assert false

    
end

module PriorityQueue = MakePriorityQueue(struct
  type t = position * int
end)

module PositionSet = Set.Make(struct
  type t = position
  let compare = compare
end)

let get_cost grid dimension get_neighbours_with_costs heuristic start_pos end_pos =
  let rec a_star pq pq_size visited =
    if PriorityQueue.is_empty pq then None else
    let (pos, cost), _ = PriorityQueue.peek pq in
    if pos = end_pos then Some cost
    else if PositionSet.mem pos visited then a_star (PriorityQueue.pop pq pq_size) (pq_size - 1) visited
    else
      let updated_visited = PositionSet.add pos visited in
      let rec iter_directions remaining_neighbours curr_pq curr_pq_size =
        match Seq.uncons remaining_neighbours with
        | None -> curr_pq, curr_pq_size
        | Some ((new_pos, move_cost), rem_neighbours) ->
          let cost_to_new_pos = cost + move_cost in
          iter_directions rem_neighbours (PriorityQueue.insert curr_pq curr_pq_size (heuristic new_pos end_pos + cost_to_new_pos) (new_pos, cost_to_new_pos)) (curr_pq_size + 1)
      in 
      let neigh = (get_neighbours_with_costs pos end_pos) in
      let new_pq, new_pq_size = iter_directions neigh (PriorityQueue.pop pq pq_size) (pq_size - 1)
    in a_star new_pq new_pq_size updated_visited

  in a_star (PriorityQueue.insert PriorityQueue.Empty 0 0 (start_pos, 0)) 1 (PositionSet.empty)

let get_cost_all_directions grid dimension get_neighbours_with_costs heuristic is_grid_mundane =
  let half_width = (dimension - 1)/2 in
  let edge_centers = if is_grid_mundane then
    List.map (fun (dx, dy) -> {x = half_width + dx * half_width; y = half_width + dy * half_width; edge = None}) directions 
  else
    List.map (fun (dx, dy) -> {x = half_width + dx * half_width; y = half_width + dy * half_width; edge = Some (dx, dy)}) directions 
  in
  List.map (
    fun start_pos -> 
      List.map (fun end_pos -> if start_pos = end_pos then Some 0 else get_cost grid dimension get_neighbours_with_costs heuristic start_pos end_pos) edge_centers
    ) edge_centers

let get_cost_from_edge_to_edge computed_costs start_edge end_edge =
  let costs_from_start_edge, _ = List.find (fun (cost_list, dir) -> dir = start_edge) (List.combine computed_costs directions) in
  let cost, _ = List.find (fun (cost, dir) -> dir = end_edge) (List.combine costs_from_start_edge directions) in
  cost

let print_all_directions_costs costs =
  let direction_names = [ "right"; "left"; "down"; "up" ] in
  List.iter (
    fun (dir_name, costs_from_particular_start) ->
      List.iter (fun (dir2_name, cost) -> 
        let cost_string = match cost with
        | None -> "infinity"
        | Some cost -> string_of_int cost
        in
        Printf.printf "From %s of centre to %s of centre costs %s\n" dir_name dir2_name cost_string
      ) (List.combine direction_names costs_from_particular_start)
    ) (List.combine direction_names costs)

let is_pos_in_bounds dimension (x, y) = 0 <= x && 0 <= y && x < dimension && y < dimension

let basic_heuristic pos end_pos = abs (end_pos.x - pos.x) + abs (end_pos.y - pos.y)

let part1 room_data starter_room =
  let (starter_recursive, starter_mundane) = CharMap.find starter_room room_data in
  let room_dimension = Array.length starter_recursive in
  let all_direction_costs_all_rooms_mundane = Seq.map (
    fun (room_name, (_, mundane_grid)) -> 
    let all_direction_cost = get_cost_all_directions mundane_grid room_dimension 
    (fun pos end_pos -> Seq.map (fun (dx, dy) -> { x = pos.x + dx; y = pos.y + dy; edge = None}) (List.to_seq directions) |> 
      Seq.filter (fun pos -> is_pos_in_bounds room_dimension (pos.x, pos.y) && mundane_grid.(pos.y).(pos.x) = Space) |>
      Seq.map (fun pos -> (pos, 1)))
    basic_heuristic true
    in (room_name, all_direction_cost)
    ) (CharMap.to_seq room_data) |> CharMap.of_seq
  in
  let costs_after_recursive_expansion = Seq.fold_left (
    fun all_directions_costs expansion_count ->
      let minimum_cost_from_edge_to_edge = CharMap.fold (fun room_name costs_list acc -> 
      List.fold_left (fun acc costs_sublist -> List.fold_left (fun acc cost -> match cost with
          | None -> acc
          | Some c -> if c = 0 then acc else min c acc
        ) acc costs_sublist) acc costs_list
      ) all_directions_costs max_int in
      Seq.map (
        fun (room_name, (recursive_grid, _)) ->
          let direction_costs_specific_grid = get_cost_all_directions recursive_grid room_dimension 
          (fun pos end_pos -> 
            let direction_costs_in_subgrid = CharMap.find (recursive_grid.(pos.y).(pos.x)) all_directions_costs in
            if pos.x = end_pos.x && pos.y = end_pos.y then
              let cost_to_correct_edge = get_cost_from_edge_to_edge direction_costs_in_subgrid (Option.get pos.edge) (Option.get end_pos.edge) in
              match cost_to_correct_edge with
              | None -> Seq.empty
              | Some cost -> Seq.return (end_pos, cost)
            else
              let possible_directions_with_costs = List.to_seq directions |> Seq.filter (fun (dx, dy) -> 
                (dx, dy) <> Option.get pos.edge &&
                is_pos_in_bounds room_dimension (pos.x + dx, pos.y + dy)) |>
                Seq.map (fun (dx, dy) ->
                let cost = get_cost_from_edge_to_edge direction_costs_in_subgrid (Option.get pos.edge) (dx, dy) in
                ((dx, dy), cost)
                ) |>
                Seq.filter (fun (dir, cost) -> Option.is_some cost)
                
              (* The +1 below is to account for travelling from one square to another *)
              in Seq.map (fun ((dx, dy), cost) -> ({ x = pos.x + dx; y = pos.y + dy; edge = Some (-dx, -dy)}, 1 + Option.get cost)) possible_directions_with_costs)
          (fun pos target_pos ->
            (abs (target_pos.x - pos.x) + abs (target_pos.y - pos.y)) * minimum_cost_from_edge_to_edge
            )
          false
          in (room_name, direction_costs_specific_grid)
      ) (CharMap.to_seq room_data) |> CharMap.of_seq
  ) all_direction_costs_all_rooms_mundane (Seq.init 9 Fun.id)
  in
  get_cost_from_edge_to_edge (CharMap.find 'T' costs_after_recursive_expansion) (-1, 0) (1, 0) |> Option.get

let () =
  let parse ic =
    let rec read_lines triple_list parse_type =
      match In_channel.input_line ic with
      | None -> triple_list
      | Some line ->
        if line = "" then read_lines triple_list ((parse_type + 1) mod 4) (* mod 4 to handle the double blank line *)
        else if parse_type = 0 then
          read_lines ((line.[6], [], []) :: triple_list) parse_type
        else if parse_type = 1 then
          match triple_list with
          | [] -> raise (Failure "List of triple should not be empty")
          | (current_room_name, current_recursive_rows, current_mundane_rows) :: remaining_triples ->
            read_lines ((current_room_name, line :: current_recursive_rows, current_mundane_rows)  :: remaining_triples) parse_type
        else if parse_type = 2 then
          match triple_list with
          | [] -> raise (Failure "List of triple should not be empty")
          | (current_room_name, current_recursive_rows, current_mundane_rows) :: remaining_triples ->
            read_lines ((current_room_name, current_recursive_rows, line :: current_mundane_rows)  :: remaining_triples) parse_type
        else
          raise (Failure "Unexpected parse type")
    in
    let parsed_as_lists = read_lines [] 0 in
    let (starter_room, _, _) = List.nth parsed_as_lists (-1 + List.length parsed_as_lists) in
    let rec convert_room_list_to_map remaining_rooms curr_map =
      match remaining_rooms with
      | [] -> curr_map
      | (room_name, recursive_rows, mundane_rows) :: rest -> 
        let new_map = CharMap.add room_name
        (
          Seq.map (fun row -> Array.init (String.length row) (fun i -> row.[i])) (List.rev recursive_rows |> List.to_seq) |> Array.of_seq,
          Seq.map (fun row -> Array.init (String.length row) (fun i -> if row.[i] = '.' then Space else Wall)) (List.rev mundane_rows |> List.to_seq) |> Array.of_seq
        ) curr_map
      in convert_room_list_to_map rest new_map
    in convert_room_list_to_map parsed_as_lists (CharMap.empty), starter_room
  in
  let rooms, starter_room = In_channel.with_open_text "input.txt" parse in
  Printf.printf "part 1: %i\n" (part1 rooms starter_room)