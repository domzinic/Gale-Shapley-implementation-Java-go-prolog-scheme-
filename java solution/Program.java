// Project CSI2120/CSI2520
// Winter 2026
// Robert Laganiere, uottawa.ca

// this is the (incomplete) Program class
public class Program {
	
	private String programID;
	private String name;
	private int quota;
	private int[] rol;

	private Resident[] matchedResidents;

	public String getPID(){
		return programID;
	}
	public String getPName(){
		return name;
	}
	public boolean hasVacancy(){
		for (int i = 0; i < matchedResidents.length; i++){
			if (matchedResidents[i] == null){
				return true;
			}
		}
		return false;
	}

	public int[] getRol(){
		return rol;
	}

	public int numOfVacancy(){
		int sum = 0;
		for (int i = 0; i < matchedResidents.length; i++){
			if (matchedResidents[i] == null){
				sum += 1;
			}
		}
		return sum;
	}

	// constructs a Program
    public Program(String id, String n, int q) {
	
		programID= id;
		name= n;
		quota= q;

		matchedResidents = new Resident[quota];
	}

    // the rol in order of preference
	public void setROL(int[] rol) {
		
		this.rol= rol;
	}
	
	// string representation
	public String toString() {
      
       return "["+programID+"]: "+name+" {"+ quota+ "}" +" ("+rol.length+")";	  
	}

	public boolean member(int residentID){
		// ready for testing
		for (Resident r : matchedResidents){
			if (r.getID() == residentID){ // '==' works b/c primitive type
				return true;
			}
		}
		return false;
	}
	public int rank(int residentID){
		// ready for testing
		int i = 0;
		for (int iid : rol){
			if (iid == residentID){
				return i;
			} else {
				i++;
			}
		}
		// if i was not returned, it was not found.
		return -1;
	}
	public Resident leastPreferred(){
		// ready for testing

		// go through rol in reverse order and see if it is in matchedResidents
		for (int i = rol.length-1; i >= 0; i--){
			int pID = rol[i];
			for (Resident r : matchedResidents){
				if (r != null && r.getID() == pID){
					return r;
				}
			}
		}
		// this return shouldnt be reached
		return null;
	}
	public void addResident(Resident r){
		// complete later

		// MatchedResidents[] is  a list of residents
		// rol[] is an array of Resident ID's, and the order is the preference.
		
		// first case: matchedResidents is not full

		for (int i = 0; i < matchedResidents.length; i++){
			if (matchedResidents[i] == null){
				// there is a spot available, add the resident.
				matchedResidents[i] = r;
				r.setMatchedProgram(this);
				return;
			}
		}

		// second case: matchedResidents is full. Find least prefferd Rank and compare to R rank
		Resident least = leastPreferred();

		int leastRank = rank(least.getID());
		int rRank = rank(r.getID());

		if (rRank != -1 && rRank < leastRank){
			// r is preffered over the least
			for (int i = 0; i < matchedResidents.length; i++){
				if (matchedResidents[i] == least){
					matchedResidents[i] = r;
					least.setMatchedProgram(null);
					r.setMatchedProgram(this);
					return;
				}

			}
		}
	

	}
}
