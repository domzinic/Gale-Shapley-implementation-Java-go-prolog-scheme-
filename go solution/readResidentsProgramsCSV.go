package main

import (
	"encoding/csv"
	"fmt"
	"os"

	//"runtime"

	"runtime"
	"strconv"
	"strings"
	"sync"
	"time"
)

// everyone can access
var wg sync.WaitGroup

type Counter struct {
	count int
	mx    sync.Mutex
}

// The Resident data type
type Resident struct {
	residentID     int
	firstname      string
	lastname       string
	rol            []string // resident rank order list
	matchedProgram string
	next           int // index of next proposed program
	mx             sync.Mutex
}

// The Program data type
type Program struct {
	programID        string
	name             string
	nPositions       int // number of positions available (quota)
	rol              []int
	matchedResidents []int
	numMatched       int
	mx               sync.Mutex
	rankMap          map[int]int
}

// Parse a resident's ROL
func parseRol(s string) []string {
	s = strings.TrimSpace(s)
	s = strings.TrimPrefix(s, "[")
	s = strings.TrimSuffix(s, "]")
	if s == "" {
		return []string{}
	}
	parts := strings.Split(s, ",")
	for i, part := range parts {
		parts[i] = strings.TrimSpace(part)
	}
	return parts
}

// Parse a program's ROL
func parseIntRol(s string) []int {
	s = strings.TrimSpace(s)
	s = strings.TrimPrefix(s, "[")
	s = strings.TrimSuffix(s, "]")
	if s == "" {
		return []int{}
	}
	parts := strings.Split(s, ",")
	var ints []int
	for _, part := range parts {
		pid, _ := strconv.Atoi(strings.TrimSpace(part))
		ints = append(ints, pid)
	}
	return ints
}

// ReadCSV reads a CSV file into a map of Resident
func ReadResidentsCSV(filename string) (map[int]*Resident, error) {

	// map to store residents by ID
	residents := make(map[int]*Resident)

	file, err := os.Open(filename)
	if err != nil {
		return nil, fmt.Errorf("unable to open file: %w", err)
	}
	defer file.Close()

	reader := csv.NewReader(file)

	// Read all records
	records, err := reader.ReadAll()
	if err != nil {
		return nil, fmt.Errorf("error reading CSV: %w", err)
	}

	// Skip header if present (assuming it is)
	for i, record := range records {
		if i == 0 && record[0] == "id" {
			continue
		}
		if len(record) < 4 {
			return nil, fmt.Errorf("invalid record at line %d: %v", i+1, record)
		}

		// Parse ID
		id, err := strconv.Atoi(record[0])
		if err != nil {
			return nil, fmt.Errorf("invalid ID at line %d: %w", i+1, err)
		}

		if _, exists := residents[id]; exists {
			fmt.Println(id)
		}

		residents[id] = &Resident{
			residentID:     id,
			firstname:      record[1],
			lastname:       record[2],
			rol:            parseRol(record[3]),
			matchedProgram: "",
		}
	}

	return residents, nil
}

// reads a CSV file into a map of Program
func ReadProgramsCSV(filename string) (map[string]*Program, error) {

	// map to store programs by ID
	programs := make(map[string]*Program)

	file, err := os.Open(filename)
	if err != nil {
		return nil, fmt.Errorf("unable to open file: %w", err)
	}
	defer file.Close()

	reader := csv.NewReader(file)

	// Read all records
	records, err := reader.ReadAll()
	if err != nil {
		return nil, fmt.Errorf("error reading CSV: %w", err)
	}

	// Skip header if present (assuming it is)
	for i, record := range records {
		if i == 0 && record[0] == "id" {
			continue
		}
		if len(record) < 4 {
			return nil, fmt.Errorf("invalid record at line %d: %v", i+1, record)
		}

		// Parse number of positions
		np, err := strconv.Atoi(record[2])
		if err != nil {
			return nil, fmt.Errorf("invalid number at line %d: %w", i+1, err)
		}

		numOfPos := 500 // to avoid o(n) when appending

		programs[record[0]] = &Program{
			programID:        record[0],
			name:             record[1],
			nPositions:       np,
			rol:              parseIntRol(record[3]),
			matchedResidents: make([]int, 0, numOfPos),
		}

	}

	// create a map for fast searches
	for _, p := range programs {
		p.rankMap = make(map[int]int)
		for rank, residentID := range p.rol {
			p.rankMap[residentID] = rank
		}
	}

	return programs, nil
}

func evaluate(rid int, pid string, residents map[int]*Resident, programs map[string]*Program, activeCounter *Counter, q chan int) {
	p := programs[pid]
	r := residents[rid]

	// program dont want resident
	r_rank, check := p.rankMap[rid]

	if !check {
		// program dosent want resident
		q <- rid
		return // exit
	}

	p.mx.Lock()
	defer p.mx.Unlock()

	// open position ?
	if p.nPositions > p.numMatched {
		p.matchedResidents = append(p.matchedResidents, rid)
		p.numMatched++

		r.mx.Lock()
		r.matchedProgram = p.name
		r.mx.Unlock()

		// decrement count
		activeCounter.mx.Lock()
		activeCounter.count--
		if activeCounter.count == 0 {
			close(q)
		}
		activeCounter.mx.Unlock()
		return // exit
	}

	//rP, b := isPreferred(rid, pid, residents, programs)

	// FIND LEAST PREFFERED
	worstRank := -1
	worstResID := -1
	for i, mID := range p.matchedResidents {
		curRank := p.rankMap[mID]
		if curRank > worstRank {
			worstRank = curRank
			worstResID = i
		}
	}

	// switch is preferred
	if r_rank < worstRank {
		tmpResID := p.matchedResidents[worstResID]

		p.matchedResidents[worstResID] = rid // swap

		r.mx.Lock()
		r.matchedProgram = p.name // update new res
		r.mx.Unlock()

		q <- tmpResID
		// no change in count since we trade

	} else {
		// resident is not preferred
		q <- rid
	}

}
func mcVitieWilson(residents map[int]*Resident, programs map[string]*Program) {
	unmatchedC := make(chan int, len(residents)*2) // chan to keep unmatched res

	var activeCounter Counter
	activeCounter.count = len(residents)

	// setup programs
	for _, p := range programs {
		p.matchedResidents = make([]int, 0)
		p.numMatched = 0
	}

	// setup residents
	for _, r := range residents {
		r.matchedProgram = "" // nil?
		r.next = 0
		unmatchedC <- r.residentID // put everyone in chan
	}

	numWorkers := runtime.NumCPU() // set to whatever works best
	var workerWG sync.WaitGroup

	for i := 0; i < numWorkers; i++ {
		workerWG.Add(1)
		go func() {
			defer workerWG.Done()

			for rid := range unmatchedC {
				offer(rid, residents, programs, unmatchedC, &activeCounter)
			}
		}()

	}
	workerWG.Wait()

	//for _, p := range programs {
	//	p.matchedResidents = make([]int, 0)
	//	p.numMatched = 0
	//}

	//for _, r := range residents {
	//	wg.Add(1)
	//	go offer(r.residentID, residents, programs)
	//}
	//wg.Wait()

}

func offer(rid int, residents map[int]*Resident, programs map[string]*Program, q chan int, activeCounter *Counter) {
	r := residents[rid]

	r.mx.Lock()
	if r.next >= len(r.rol) { // r did not find a program
		r.matchedProgram = "None"
		r.mx.Unlock()
		// fix count and check for finish
		activeCounter.mx.Lock()
		defer activeCounter.mx.Unlock()
		activeCounter.count--
		if activeCounter.count == 0 {
			close(q) // no more res, close chans
		}
		return // exit
	}

	pid := r.rol[r.next] // get next program
	r.next++
	r.mx.Unlock()

	evaluate(rid, pid, residents, programs, activeCounter, q)

}

// Example usage
func main() {

	//runtime.GOMAXPROCS(runtime.NumCPU())

	// read residents
	residents, err := ReadResidentsCSV("residentsLarge.csv")
	if err != nil {
		fmt.Println("Error:", err)
		return
	}

	for _, p := range residents {
		fmt.Printf("ID: %d, Name: %s %s, Rol: %v\n", p.residentID, p.firstname, p.lastname, p.rol)
	}

	programs, err := ReadProgramsCSV("programsLarge.csv")
	if err != nil {
		fmt.Println("Error:", err)
		return
	}

	for _, p := range programs {
		fmt.Printf("ID: %s, Name: %s, Number of pos: %d, Number of applicants: %d\n", p.programID, p.name, p.nPositions, len(p.rol))
	}

	fmt.Printf("\nNMD: %v", programs["NMD"])

	// run matching
	start := time.Now()
	mcVitieWilson(residents, programs)
	end := time.Now()

	unmatchedRes := 0
	pSpots := 0
	// calculate stats
	for _, r := range residents {
		if r.matchedProgram == "" || r.matchedProgram == "None" {
			unmatchedRes++
		}
	}
	for _, p := range programs {
		diff := p.nPositions - p.numMatched
		pSpots += diff
	}

	fmt.Println("lastname,firstname,residentID,programID,name")
	for _, r := range residents {
		p, bool := programs[r.matchedProgram]
		if bool {
			fmt.Printf("%s,%s,%d,%s,%s\n", r.lastname, r.firstname, r.residentID, r.matchedProgram, p.name)
		} else {
			fmt.Printf("%s,%s,%d,%s,%s\n", r.lastname, r.firstname, r.residentID, "None", "No match found")
		}
	}
	fmt.Printf("\nNumber of unmatched residents:%d\nNumber of positions available:%d\n", unmatchedRes, pSpots)

	fmt.Printf("Execution time: %s", end.Sub(start))
}
