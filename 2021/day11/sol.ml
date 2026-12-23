module IntSet = Set.Make(Int)

let get_neighbours (x,y) width height =
  let unfiltered = [(x+1, y);(x-1, y);(x, y+1);(x, y-1);(x+1, y+1);(x-1, y-1);(x-1, y+1);(x+1, y-1);] in
  List.filter (fun (x',y') -> x' >= 0 && y' >= 0 && x' < width && y' < height) unfiltered

let simulate_flashes grid width height initial_flash_locations =
  let rec dfs current_flashing_positions all_historical_positions = 
  match current_flashing_positions width
  | [] -> all_historical_positions
  | (x, y) :: rest ->
    let neighbours = get_neighbours (x,y) width height in
    let rec recurse_neighbours remaining_neighbours updated_flashing_positions =
      match remaining_neighbours with
      | [] -> current_flashing_positions
      | (x',y') :: new_remaining_neighbours ->
        if grid.(x').(y') = 10 then
          (x')
    in
  in
  []

let step_grid grid width height =
  let rec recurse_height j =
    let rec recurse_width i list_to_add_to =
      if i = width then
        list_to_add_to
      else (
        grid.(j).(i) <- grid.(j).(i) + 1;
        if grid.(j).(i) = 10 then
          (i,j) :: recurse_width (i+1) list_to_add_to
        else
          recurse_width (i+1) list_to_add_to
      )
    in
    if j = height then
      []
    else
      recurse_width 0 (recurse_height (j+1))
  in 
  let initial_flash_locations = recurse_height 0 in
  let flash_list = simulate_flashes grid width height initial_flash_locations in
  List.iter (fun (x,y) -> grid.(y).(x) <- 0;) flash_list;
  List.length flash_list
    

let part1 grid =
  let total = ref 0 in
  let width = Array.length (grid.(0)) in
  let height = Array.length grid in
  for iter = 1 to 100 do
    let flash_count = step_grid grid width height in
    total := !total + flash_count
  done;
  !total

let () =
  let parse_line line =
    Array.init (String.length line) (fun i -> int_of_char line.[i])
  in

  let read_to_list ic =
      let rec read_line ic lines_so_far =
        match In_channel.input_line ic with
        | None -> lines_so_far
        | Some line -> read_line ic ((parse_line line) :: lines_so_far)
      in read_line ic []
  in

  let read ic = Array.of_list @@ read_to_list ic in
    
  let grid = In_channel.with_open_text "input.txt" read in
  Printf.printf "Part 1 %i\n" (part1 grid)