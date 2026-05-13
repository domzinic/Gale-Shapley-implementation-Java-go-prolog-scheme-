import java.util.HashMap;
import java.util.ArrayList;
import java.util.Map;
public class StableMatching {
	

	public static void main(String[] args) {
		
		
		try {
			
			GaleShapley gs= new GaleShapley(args[0],args[1]);
			
			//System.out.println(gs.residents);
			//System.out.println(gs.programs);

			System.out.println("lastname,firstname,residentID,programID,name");
			for (Map.Entry<Integer, Resident> entry : gs.residents.entrySet()){
				Resident r = entry.getValue();
				Integer k = entry.getKey();
				String pID, pName;
				if (r.getMatchedProgram() == null){
					pID = "XXX";
					pName = "NOT_MATCHED";
				} else {
					pID = r.getMatchedProgram().getPID();
					pName = r.getMatchedProgram().getPName();
				}
				System.out.println(r.getLastname() + "," + r.getFirstname() + "," + k + "," + pID + "," + pName);
				
			}

			int unRes = 0;
			for (Map.Entry<Integer, Resident> entry3 : gs.residents.entrySet()){
				if (entry3.getValue().getMatchedProgram() == null){
					unRes++;
				}
			}
			System.out.println("\nNumber of unmatched residents: "+unRes);



			int numOfSpots = 0;
			for (Map.Entry<String, Program> entry2 : gs.programs.entrySet()){
				numOfSpots += entry2.getValue().numOfVacancy();
			}

			System.out.println("\nNumber of positions available: "+ numOfSpots+"\n");


			
        } catch (Exception e) {
            System.err.println("Error reading the file: " + e.getMessage());
            e.printStackTrace(); //debug
        }
	}
}