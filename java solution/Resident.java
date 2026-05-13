// Project CSI2120/CSI2520
// Winter 2026
// Robert Laganiere, uottawa.ca

// this is the (incomplete) Resident class
public class Resident {
	
	private int residentID;
	private String firstname;
	private String lastname;
	private String[] rol;

	// added
	private Program matchedProgram;
	private int matchedRank;
	// maybe do Integer to have null rank?
	
	// constructs a Resident
    public Resident(int id, String fname, String lname) {
	
		residentID= id;
		firstname= fname;
		lastname= lname;
	}

    // the rol in order of preference
	public void setROL(String[] rol) {
		
		this.rol= rol;
	}
	
	// string representation
	public String toString() {
      
       return "["+residentID+"]: "+firstname+" "+ lastname+" ("+rol.length+")";	  
	}

	// Getters
	public int getID(){
		return residentID;
	}
	public String getFirstname(){
		return firstname;
	}
	public String getLastname(){
		return lastname;
	}
	public String[] getRol(){
		return rol;
	}
	public Program getMatchedProgram(){
		return matchedProgram;
	}
	public int getMatchedRank(){
		return matchedRank;
	}
	// setters
	//setROL already provided 

	public void setID(int k){
		residentID = k;
	}
	public void setFirstname(String k){
		firstname = k;
	}
	public void setLastname(String k){
		lastname = k;
	}
	public void setMatchedProgram(Program m){
		matchedProgram = m;
	}
	public void setMatchedRank(int k){
		matchedRank = k;
	}




}