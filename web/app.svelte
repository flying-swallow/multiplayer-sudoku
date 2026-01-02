<script lang="ts">
  import { onMount } from "svelte";

  type Cell = {
    value: number | null;
    candidates: Set<number>;
    fixed: boolean;
  };

  let grid: Cell[] = $state(
    Array.from({ length: 81 }, () => ({
      value: null,
      candidates: new Set(),
      fixed: false,
    })),
  );

  let selectedIndex: number | null = $state(null);
  let isCandidateMode = $state(false);

  function selectCell(index: number) {
    selectedIndex = index;
  }

  function handleNumberInput(number: number) {
    if (selectedIndex === null) return;
    const cell = grid[selectedIndex];
    if (cell.fixed) return;

    if (isCandidateMode) {
      if (cell.candidates.has(number)) {
        cell.candidates.delete(number);
      } else {
        cell.candidates.add(number);
      }
      // Re-trigger reactivity for Set if needed, usually Svelte 5 handles fine but Set mutation might need help 
      // explicitly reassigning to trigger reactivity in some contexts, but let's try direct mutation first or new Set.
      // Svelte 5 $state with Set needs reassignment or specific methods if it's a proxy. 
      // Safest is to re-assign for deep reactivity if simple mutation doesn't trigger.
      grid[selectedIndex].candidates = new Set(cell.candidates); 
    } else {
      grid[selectedIndex].value = number;
      grid[selectedIndex].candidates.clear();
      grid[selectedIndex].candidates = new Set(); // clear candidates on set value
    }
  }

  function clearCell() {
    if (selectedIndex === null) return;
    const cell = grid[selectedIndex];
    if (cell.fixed) return;
    
    grid[selectedIndex].value = null;
    grid[selectedIndex].candidates.clear();
    grid[selectedIndex].candidates = new Set();
  }

  function toggleMode() {
    isCandidateMode = !isCandidateMode;
  }

  // Handle keyboard input for convenience
  function handleKeydown(event: KeyboardEvent) {
    if (selectedIndex === null) return;
    
    const key = event.key;
    if (key >= '1' && key <= '9') {
      handleNumberInput(parseInt(key));
    } else if (key === 'Backspace' || key === 'Delete') {
      clearCell();
    } else if (key === 'c' || key === 'C') { // 'C' for toggle candidate mode might be useful shortcut
        toggleMode();
    }
  }

</script>

<svelte:window onkeydown={handleKeydown}/>

<div class="flex flex-col md:flex-row h-screen bg-gray-900 text-white font-headline p-4 gap-6 items-center justify-center">
  
  <!-- Game Board -->
  <div class="grid grid-cols-9 border-4 border-gray-700 bg-gray-800 shadow-2xl rounded-lg overflow-hidden">
    {#each grid as cell, index}
      <!-- 
        Grid borders logic: 
        Thick borders for 3x3 boxes. 
        Right border if (index + 1) % 3 === 0 && (index + 1) % 9 !== 0
        Bottom border if Math.floor(index / 9) % 3 === 2 && Math.floor(index / 9) !== 8
      -->
      <!-- svelte-ignore a11y_click_events_have_key_events -->
      <!-- svelte-ignore a11y_no_static_element_interactions -->
      <div 
        class="w-12 h-12 md:w-16 md:h-16 flex items-center justify-center border border-gray-600 cursor-pointer relative transition-colors duration-150
          {selectedIndex === index ? 'bg-blue-600/40' : 'hover:bg-gray-700'}
          {(index + 1) % 3 === 0 && (index + 1) % 9 !== 0 ? 'border-r-4 border-r-gray-700' : ''}
          {Math.floor(index / 9) % 3 === 2 && Math.floor(index / 9) !== 8 ? 'border-b-4 border-b-gray-700' : ''}
          {cell.value ? 'text-2xl md:text-3xl font-bold' : ''}
        "
        onclick={() => selectCell(index)}
      >
        {#if cell.value}
          <span class="animate-in zoom-in duration-200">{cell.value}</span>
        {:else}
          <div class="grid grid-cols-3 gap-0.5 w-full h-full p-1">
            {#each Array(9) as _, i}
              <div class="flex items-center justify-center text-[8px] md:text-[10px] text-gray-400">
                {#if cell.candidates.has(i + 1)}
                 {i + 1}
                {/if}
              </div>
            {/each}
          </div>
        {/if}
      </div>
    {/each}
  </div>

  <!-- Sidebar Controls -->
  <div class="flex flex-col gap-4 w-full md:w-64">
    <div class="bg-gray-800 p-6 rounded-xl shadow-lg border border-gray-700">
        <h2 class="text-xl font-bold mb-4 text-blue-400 text-center">Controls</h2>
        
        <!-- Mode Toggle -->
        <button 
            class="w-full mb-6 py-2 px-4 rounded-lg font-semibold transition-all duration-200 flex items-center justify-center gap-2
            {isCandidateMode ? 'bg-purple-600 hover:bg-purple-500 shadow-[0_0_15px_rgba(147,51,234,0.5)]' : 'bg-blue-600 hover:bg-blue-500 shadow-[0_0_15px_rgba(37,99,235,0.5)]'}
            "
            onclick={toggleMode}
        >
            <span>{isCandidateMode ? '✎ Candidate Mode' : '✎ Normal Mode'}</span>
        </button>

        <!-- Number Pad -->
        <div class="grid grid-cols-3 gap-2 mb-4">
            {#each Array(9) as _, i}
                <button 
                    class="h-12 rounded-md bg-gray-700 hover:bg-gray-600 border border-gray-600 text-xl font-bold transition-transform active:scale-95 shadow-md hover:shadow-lg hover:border-blue-400"
                    onclick={() => handleNumberInput(i + 1)}
                >
                    {i + 1}
                </button>
            {/each}
        </div>

        <!-- Clear Button -->
         <button 
            class="w-full py-2 px-4 rounded-lg bg-red-600/80 hover:bg-red-500 text-white font-semibold transition-all duration-200 shadow-md hover:shadow-red-500/30 active:scale-95"
            onclick={clearCell}
        >
            Clear Cell
        </button>
    </div>

    <!-- Instructions / Info -->
    <div class="bg-gray-800 p-4 rounded-xl border border-gray-700 text-sm text-gray-400">
        <p class="mb-2">Select a cell and use the number pad or keyboard (1-9) to fill it.</p>
        <p>Use "Candidate Mode" to make notes.</p>
    </div>
  </div>

</div>
