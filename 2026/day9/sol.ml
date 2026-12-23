module IntSet = Set.Make(Int)

type cellType = Obstruction | Damaged | Vertical | Horizontal | DRTrace | DLTrace | URTrace | ULTrace

let directions = [ (-1, 0); (1, 0); (0, -1); (0, 1)]

let trace_types = [ Vertical; Horizontal; DRTrace; DLTrace; URTrace; ULTrace ]

let get_trace_outputs cell =
  let left = (-1, 0) in let right = (1, 0) in let up = (0, -1) in let down = (0, 1) in
  match cell with
  | Vertical -> [ up; down ]
  | Horizontal -> [ left ; right ]
  | DRTrace -> [ down; right ]
  | DLTrace -> [ down; left ]
  | URTrace -> [ up; right ]
  | ULTrace -> [ up; left ]
  | _ -> raise (Failure "Expected trace type")

let get_cell_type_from_char c =
  match c with
  | '.' -> Damaged
  | '#' -> Obstruction
  | '|' -> Vertical
  | '-' -> Horizontal
  | 'L' -> URTrace
  | 'F' -> DRTrace
  | 'J' -> ULTrace
  | '7' -> DLTrace
  | _ -> raise (Failure "Unexpected char")

let cell_type_to_char cell_type = 
  match cell_type with
  | Damaged -> '.'
  | Obstruction -> '#'
  | Vertical -> '|'
  | Horizontal -> '-'
  | DRTrace -> 'F'
  | DLTrace -> '7'
  | URTrace -> 'L'
  | ULTrace -> 'J'

let print_grid grid width height =
  Array.iter (fun row -> String.init width (fun i -> cell_type_to_char row.(i)) |> print_endline) grid

let print_cell cell =
  let str = match cell with
  | Obstruction -> "Obstruction"
  | Damaged -> "Damaged Trace"
  | Vertical -> "Vertical Trace"
  | Horizontal -> "Horizontal Trace"
  | DRTrace -> "DR Trace"
  | DLTrace -> "DL Trace"
  | URTrace -> "UR Trace"
  | ULTrace -> "UL Trace"
  in print_endline str

let location_in_bounds width height (x, y) = 0 <= x && x < width && 0 <= y && y < height

let get_permitted_and_required_directions grid width height (x, y) =
  let permitted_directions = List.filter (
    fun (dx, dy) -> let (nx, ny) = (x + dx, y + dy) in
    location_in_bounds width height (nx, ny) && match grid.(ny).(nx) with
    | Obstruction -> false
    | Damaged -> true
    | cell_type -> List.exists (fun (tx, ty) -> tx = -dx && ty == -dy) (get_trace_outputs cell_type)
  ) directions in
  let required_directions = List.filter (
    fun (dx, dy) -> let (nx, ny) = (x + dx, y + dy) in
    location_in_bounds width height (nx, ny) &&
    let n_cell = grid.(ny).(nx) in
    List.mem n_cell trace_types &&
    List.exists (fun (tx, ty) -> tx = -dx && ty == -dy) (get_trace_outputs n_cell)
  ) directions in
  (permitted_directions, required_directions)

let deduce_trace_type grid width height (x, y) =
  let (permitted_directions, required_directions) = get_permitted_and_required_directions grid width height (x, y) in
  let trace_outputs =
  if List.exists (fun dir -> not (List.exists (fun permitted_dir -> dir = permitted_dir) permitted_directions)) required_directions then
    raise (Failure "required direction was not permitted")
  else if List.length permitted_directions < 2 then
    raise (Failure "Trace impossible: no valid type")
  else if List.length permitted_directions = 2 then
    Some permitted_directions
  else if List.length required_directions = 2 then
    Some required_directions
  else None
  in 
  (* Printf.printf "(%i, %i): %i %i\n" x y (List.length permitted_directions) (List.length required_directions); *)
  match trace_outputs with
  | None -> None
  | Some (required_outputs) -> Some (List.find (
      fun trace_type -> let outputs = get_trace_outputs trace_type in
      List.equal ( = ) (List.sort compare outputs) (List.sort compare required_outputs)
    ) trace_types)

let get_base_print_cost cell =
  match cell with
  | Obstruction -> 0
  | Damaged -> 0
  | Vertical -> 2
  | Horizontal -> 3
  | DRTrace -> 5
  | DLTrace -> 7
  | URTrace -> 11
  | ULTrace -> 13

let get_position_factor (x, y) =
  1 + y + x * 1000

let get_print_cost grid width height =
  let (cost, _) = Array.fold_left (
    fun (cost, y) row -> let (row_cost, _) = Array.fold_left (
      fun (cost, x) cell -> (cost + (get_base_print_cost cell) * (get_position_factor (x, y)), x + 1)
    ) (0, 0) row
    in
    (cost + row_cost, y + 1)
  ) (0, 0) grid
in cost

let fill_forced_positions grid =
  let height = Array.length grid in
  let width = Array.length grid.(0) in
  (* Excuse the imperative programming *)
  let rec try_deduce_grid () =
    let deduction_occurred = ref false in
    for y = 0 to height - 1 do
      for x = 0 to width - 1 do
        if grid.(y).(x) = Damaged then
          match deduce_trace_type grid width height (x, y) with
          | None -> ()
          | Some trace_type -> grid.(y).(x) <- trace_type; deduction_occurred := true
      done
    done;
    if !deduction_occurred then try_deduce_grid ()
  in try_deduce_grid ()

let part1 grid =
  let height = Array.length grid in
  let width = Array.length grid.(0) in
  fill_forced_positions grid;
  get_print_cost grid width height

let find_non_obstruction_in_grid grid width height =
  let rec iter_x x =
    let rec iter_y y =
      if y >= height then None else
      if grid.(y).(x) != Obstruction && grid.(y).(x) != Damaged then Some (x, y) else iter_y (y + 1)
    in 
    match iter_y 0 with
    | Some (x,y) -> (x,y)
    | None -> iter_x (x + 1)
  in iter_x 0

let coordinates_to_int grid width (x,y) = y * width + x

let check_if_setting_location_makes_neighbour_traces_unreachable grid width height (x, y) =
  let is_unreachable (x, y) =
    let is_direction_possible (dx, dy) = location_in_bounds width height (x + dx, y + dy) &&
    (let neighbour_type = grid.(y + dy).(x + dx) in neighbour_type = Damaged || 
    (neighbour_type <> Obstruction && List.exists (fun (tx, ty) -> (x + dx + tx, y + dy + ty) = (x, y)) (get_trace_outputs neighbour_type)))
    in
    let possible_direction_count = List.fold_left (fun acc dir -> acc + (if is_direction_possible dir then 1 else 0)) 0 directions in
    possible_direction_count < 2
  in
  let directions_to_check = List.filter (
    fun (dx, dy) -> location_in_bounds width height (x + dx, y + dy) && grid.(y + dy).(x + dx) = Damaged && (not (List.mem (dx, dy) (get_trace_outputs grid.(y).(x))))
  ) directions
  in
  let res = 
  List.exists (fun (dx, dy) -> is_unreachable (x + dx, y + dy)) directions_to_check in
  (* if res then (let (ux, uy) = List.find (fun (dx, dy) -> is_unreachable (x + dx, y + dy)) directions_to_check in 
    Printf.printf "(%i, %i) made (%i, %i) unreachable \n" x y (x + ux) (y + uy);
    print_cell grid.(y + uy).(x + ux)); *)
  res


let part2 grid =
  let height = Array.length grid in
  let width = Array.length grid.(0) in
  fill_forced_positions grid;
  let rec backtrack (x, y) prev_pos initial_pos repaired_count amount_to_repair visited =
    (* Printf.printf "(%i, %i) %i %i\n" x y repaired_count amount_to_repair; *)
    (* if (x, y) = (1, 4) then begin print_endline "====="; print_grid grid width height end; *)
    if repaired_count = amount_to_repair && (x, y) = initial_pos then true else
    let coords_as_int = coordinates_to_int grid width (x, y) in
    if IntSet.mem (coords_as_int) visited then false
    else let updated_visited = IntSet.add coords_as_int visited in
    match grid.(y).(x) with
    | Obstruction -> raise (Failure "should never reach obstacle")
    | Horizontal | Vertical | DLTrace | DRTrace | ULTrace | URTrace -> 
      let trace_outputs = get_trace_outputs grid.(y).(x) in
      let (dx, dy) = match prev_pos with
      | None -> List.hd trace_outputs (* arbitarily choose output direction *)
      | Some (prev_x, prev_y) -> List.find (fun (tx, ty) -> (x + tx, y + ty) <> (prev_x, prev_y)) trace_outputs
      in
      (* Printf.printf "dir: (%i, %i) \n" dx dy;
      Printf.printf "sum: (%i, %i) \n" (x + dx) (y + dy); *)
      backtrack (x + dx, y + dy) (Some (x, y)) initial_pos repaired_count amount_to_repair updated_visited
    | Damaged -> let (permitted_directions, required_directions) = get_permitted_and_required_directions grid width height (x, y) in
      (* Printf.printf "lengths: %i, %i\n" (List.length permitted_directions) (List.length required_directions); *)
      let trace_type_possibilities = List.filter (
        fun tt -> let outputs = get_trace_outputs tt in
        List.for_all (fun output -> List.mem output permitted_directions && 
        List.for_all (fun req -> List.mem req outputs) required_directions) outputs
      ) trace_types in
      (* if (x, y) = (1, 4) then begin let (prev_x, prev_y) = Option.value ~default:(0,0) prev_pos in Printf.printf "prev: (%i, %i). repaired: %i. possibilities: " prev_x prev_y repaired_count; List.iter (fun p -> Printf.printf "%c " (cell_type_to_char p)) trace_type_possibilities; print_newline (); end; *)
      let rec iter_possible_trace_types remaining_possibilities =
        match remaining_possibilities with
        | [] -> false
        | trace_type :: rest -> 
          match prev_pos with
          | None -> assert false (* We set things up so that prev_pos is only None initially, and that the intial position is not damaged*)
          | Some (prev_x, prev_y) ->
            let (dx, dy) = List.find (fun (tx, ty) -> (x + tx, y + ty) <> (prev_x, prev_y)) (get_trace_outputs trace_type) in
            grid.(y).(x) <- trace_type;
            if check_if_setting_location_makes_neighbour_traces_unreachable grid width height (x, y) then begin
              grid.(y).(x) <- Damaged; 
              (* Printf.printf "(%i, %i) %i %i\n" x y repaired_count amount_to_repair; 
              print_cell trace_type; print_grid grid width height; raise (Failure "no");false) *)
              iter_possible_trace_types rest
            end else if backtrack (x + dx, y + dy) (Some (x, y)) initial_pos (repaired_count + 1) amount_to_repair updated_visited then
              true
            else begin
              grid.(y).(x) <- Damaged; iter_possible_trace_types rest end
      in iter_possible_trace_types trace_type_possibilities
    in
  
  let damaged_count = Array.fold_left (fun acc row -> Array.fold_left (fun acc c -> acc + (if c = Damaged then 1 else 0)) acc row) 0 grid in
  let initial_pos = find_non_obstruction_in_grid grid width height in
  let found_single_connected_circuit = backtrack initial_pos  None initial_pos 0 damaged_count (IntSet.empty) in
  assert found_single_connected_circuit;
  (* let (perm_test, _) = get_permitted_and_required_directions grid width height (1,4) in
  let trace_type_possibilities = List.filter (
    fun tt -> let outputs = get_trace_outputs tt in
    Printf.printf "%c:\n " (cell_type_to_char tt);
    print_string "\toutputs "; List.iter (fun (dx, dy) -> Printf.printf "(%i, %i), " dx dy) outputs; print_newline ();
    print_string "\tpermitted outputs "; List.iter (fun (dx, dy) -> Printf.printf "(%i, %i), " dx dy) perm_test; print_newline ();
    List.for_all (fun output -> List.mem output perm_test) outputs
  ) trace_types in
  List.iter (fun p -> Printf.printf "%c " (cell_type_to_char p)) trace_type_possibilities; print_newline ();
  List.iter (fun (dx, dy) -> Printf.printf "(%i, %i)\n" dx dy) perm_test; *)
  (* Printf.printf "%i\n" (List.length perm_test); *)
  print_grid grid width height;
  get_print_cost grid width height

let () =
  let parse_line line =
    String.fold_right (fun char list -> get_cell_type_from_char char :: list) line []
  in
  let rec read ic =
    match In_channel.input_line ic with
    | None -> []
    | Some line -> (parse_line line |> Array.of_list) :: read ic
  in
  let grid = In_channel.with_open_text "input.txt" (fun ic -> read ic |> Array.of_list) in
  Printf.printf "Part 1: %i\n" (part1 grid);
  Printf.printf "Part 2: %i\n" (part2 grid)