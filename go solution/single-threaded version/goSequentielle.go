package main

import (
	"encoding/csv"
	"fmt"
	"os"
	"strconv"
	"strings"
	"time"
)

// The Resident data type
type Resident struct {
	residentID     int
	firstname      string
	lastname       string
	rol            []string // resident rank order list
	matchedProgram string
	next           int // index of next proposed program
}

// The Program data type
type Program struct {
	programID        string
	name             string
	nPositions       int // number of positions available (quota)
	rol              []int
	matchedResidents []int
	numMatched       int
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

		programs[record[0]] = &Program{
			programID:  record[0],
			name:       record[1],
			nPositions: np,
			rol:        parseIntRol(record[3]),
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

func offer(rid int, residents map[int]*Resident, programs map[string]*Program) {

	r := residents[rid]

	if r.next >= len(r.rol) {
		r.matchedProgram = "None"
		return // done
	}

	nextP := r.rol[r.next]
	r.next++

	evaluate(rid, nextP, residents, programs)

}
func evaluate(rid int, pid string, residents map[int]*Resident, programs map[string]*Program) {
	p := programs[pid]
	r := residents[rid]

	// program dont want resident
	r_rank, check := p.rankMap[rid]

	if !check {
		// program dosent want resident
		offer(rid, residents, programs)
		return // exit
	}

	// open position ?
	if p.nPositions > p.numMatched {
		p.matchedResidents = append(p.matchedResidents, rid)
		p.numMatched++

		r.matchedProgram = p.programID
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

		r.matchedProgram = p.programID // update new res

		// re match old one
		func(rem int) {
			removed := residents[rem]
			removed.matchedProgram = ""

			offer(rem, residents, programs)
		}(tmpResID)

	} else {
		// resident is not preferred
		offer(rid, residents, programs)
	}

}
func mcVitieWilson(residents map[int]*Resident, programs map[string]*Program) {

	// setup for algorithm
	for _, r := range residents {
		r.matchedProgram = "None" // nil?
		r.next = 0
	}
	for _, p := range programs {
		p.matchedResidents = make([]int, 0)
		p.numMatched = 0
	}

	for _, r := range residents {
		offer(r.residentID, residents, programs)
	}

}

// Example usage
func main() {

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
