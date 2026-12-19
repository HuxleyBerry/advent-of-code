type cell = | Path | Crystal | Robot | Shelter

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
  type t = (int * int) * int
end)

module PriorityQueue2 = MakePriorityQueue(struct
  type t = (int * int) list * int
end)

module IntSet = Set.Make(Int)

module RobotPositionList = struct 
  type t = (int * int) list
  let compare = List.compare (compare)
end

module RobotPositionListSet = Set.Make(RobotPositionList)

let pos_to_int (x, y) width = y * width + x

let directions = [ (-1, 0); (1, 0); (0, -1); (0, 1)]

let determine_fewest_instructions_specific_robot grid width height (rx, ry) (sx, sy) =
  let heuristic (x, y) = abs (x - sx) + abs (y - sy) in
  let rec a_star pq pq_size visited =
    let ((rx, ry), distance), _ = PriorityQueue.peek pq in
    if (rx, ry) = (sx, sy) then distance else
    let updated_visited = IntSet.add (pos_to_int (rx, ry) width) visited in
    let rec iter_directions remaining_dirs current_pq current_pq_size =
      match remaining_dirs with
      | [] -> a_star current_pq current_pq_size updated_visited
      | (dx, dy) :: rest ->
        let (nx, ny) = (rx + dx, ry + dy) in
        let new_distance = distance + 1 in
        if grid.(ny).(nx) = Crystal then
          iter_directions rest current_pq current_pq_size
        else if IntSet.mem (pos_to_int (nx, ny) width) updated_visited then
          iter_directions rest current_pq current_pq_size
        else 
          iter_directions rest (PriorityQueue.insert current_pq current_pq_size (new_distance + heuristic (nx, ny)) ((nx, ny), new_distance)) (current_pq_size + 1)
    in iter_directions directions (PriorityQueue.pop pq pq_size) (pq_size - 1)
  in
  let initial_pq = PriorityQueue.insert (PriorityQueue.Empty) 0 (heuristic (rx, ry)) ((rx, ry), 0)
  in a_star initial_pq 1 IntSet.empty

let get_robot_shelter_pairs grid width height =
  let sequence_through_grid_column_at_a_time = (Seq.flat_map (fun x -> Seq.init height (fun y -> (x,y))) (Seq.init width Fun.id)) in
  let robot_locations = Seq.filter (fun (x, y) -> grid.(y).(x) = Robot) sequence_through_grid_column_at_a_time in 
  let shelter_locations = Seq.filter (fun (x, y) -> grid.(y).(x) = Shelter) sequence_through_grid_column_at_a_time in
  Seq.zip robot_locations shelter_locations

let determine_fewest_instructions_move_separately grid width height =
  let robot_shelter_pairs = get_robot_shelter_pairs grid width height in
  Seq.fold_left (fun acc (robot_loc, shelter_loc) -> acc + determine_fewest_instructions_specific_robot grid width height robot_loc shelter_loc) 0 robot_shelter_pairs

let determine_fewest_instructions_move_together grid width height =
  let robot_shelter_pairs = get_robot_shelter_pairs grid width height in
  let initial_robot_positions = Seq.map (fun (r, s) -> r) robot_shelter_pairs |> List.of_seq in
  List.iter (fun (rx, ry) -> Printf.printf "(%i, %i)" rx ry) initial_robot_positions;
  print_newline ();
  let shelter_positions = Seq.map (fun (r, s) -> s) robot_shelter_pairs |> List.of_seq in
  let get_max_x_offset = List.fold_left2 (fun acc (sx, sy) (rx, ry) -> max acc (abs (rx - sx))) 0 shelter_positions in
  let get_max_y_offset = List.fold_left2 (fun acc (sx, sy) (rx, ry) -> max acc (abs (ry - sy))) 0 shelter_positions in
  let heuristic robot_positions = get_max_x_offset robot_positions + get_max_y_offset robot_positions in
    let rec a_star pq pq_size visited =
    let (position_list, distance), _ = PriorityQueue2.peek pq in
    if List.for_all2 (fun r_pos s_pos -> r_pos = s_pos) position_list shelter_positions then distance else
    if RobotPositionListSet.mem position_list visited then a_star (PriorityQueue2.pop pq pq_size) (pq_size - 1) visited else
    let updated_visited = RobotPositionListSet.add position_list visited in
    let rec iter_directions remaining_dirs current_pq current_pq_size =
      match remaining_dirs with
      | [] -> a_star current_pq current_pq_size updated_visited
      | (dx, dy) :: rest ->
        let new_positions = List.map (
          fun (rx, ry) -> if grid.(ry + dy).(rx + dx) = Crystal then (rx, ry) else (rx + dx, ry + dy)
          ) position_list in
        let new_distance = distance + 1 in
        if RobotPositionListSet.mem new_positions updated_visited then
          iter_directions rest current_pq current_pq_size
        else 
          iter_directions rest (PriorityQueue2.insert current_pq current_pq_size (new_distance + heuristic new_positions) (new_positions, new_distance)) (current_pq_size + 1)
    in iter_directions directions (PriorityQueue2.pop pq pq_size) (pq_size - 1)
  in
  let initial_pq = PriorityQueue2.insert (PriorityQueue2.Empty) 0 (heuristic initial_robot_positions) (initial_robot_positions, 0)
  in let res = a_star initial_pq 1 RobotPositionListSet.empty in
  print_endline @@ string_of_int res;
  res

let score_grids scorer grids  = 
  List.fold_left (fun acc (grid, width, height) -> acc * scorer grid width height) 1 grids

let part1 = score_grids determine_fewest_instructions_move_separately
let part2 = score_grids determine_fewest_instructions_move_together

let parse_line line =
  Seq.map (
    fun c -> match c with
    | '#' -> Crystal
    | '.' -> Path
    | '@' -> Robot
    | 'S' -> Shelter
    | _ -> assert false
  )
  (String.to_seq line) |> Array.of_seq

let () =
  let parse ic =
    let rec iter grids_list current_grid =
    match In_channel.input_line ic with
    | None -> (Array.of_list current_grid) :: grids_list
    | Some line -> 
      if String.length line = 0 then 
        iter ((Array.of_list current_grid) :: grids_list) []
      else
        iter grids_list (parse_line line :: current_grid)

    in
    let grids_list = iter [] [] in
    List.map (fun grid -> (grid, Array.length grid.(0), Array.length grid)) grids_list
  in
  let grids = In_channel.with_open_text "input.txt" parse in
  Printf.printf "Part 1: %i\n" (part1 grids);
  Printf.printf "Part 2: %i\n" (part2 grids);