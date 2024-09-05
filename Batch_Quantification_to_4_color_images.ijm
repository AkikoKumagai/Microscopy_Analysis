//Batch processing for image Quantification

//Make an input folder that contains image files to be processd.

//Check Metadata of the image files and change line 41 to select DAPI channel for ROI. Also, you can change the color of the image output in line 84.
//If you change color, you may need to change lines 78, 81, 84.

//Adjust the values of setMinAndMax in 81, 85, 89, and 93 to get correct exposure for the output images. 


Dialog.create("Information");
Dialog.setInsets(0, 0, 0);
Dialog.addMessage("Choose input folder");
Dialog.show();

input = getDirectory("/Volumes/Expansion/"); //assign input folder

quantified = File.getParent(input) + File.separator + "Quantified" + File.separator;
File.makeDirectory(quantified);  //This makes a folder called "quantified" in input folder.

roisets = quantified + File.separator + "Roisets";
File.makeDirectory(roisets); 

results = quantified + File.separator + "Results";
File.makeDirectory(results); 

images = quantified + File.separator + "Images";
File.makeDirectory(images); 

background = quantified + File.separator + "Background" + File.separator;
File.makeDirectory(background); 

background_results = background + File.separator + "Background_Results";
File.makeDirectory(background_results); 

temp = quantified + File.separator + "temp";
File.makeDirectory(temp); 

list = getFileList(input); //get list of files

for (image=0; image<list.length; image++){ //start of loop for opening images
full = input + list[image]; //reads the images sequentially from the list array

path = input + list[image];
print(path);
run("Bio-Formats Importer", "open=["+ path +"] autoscale color_mode=Default open_all_series quiet display_metadata rois_import=[ROI manager] split_channels view=[Standard ImageJ]) stack_order=Default");

fileName = File.nameWithoutExtension;
selectWindow(fileName + ".czi - C=0");
run("Z Project...", "projection=[Sum Slices]");
saveAs("Tiff", quantified + "/temp/" + "SUM - C=0.tif");
selectWindow(fileName + ".czi - C=1");
run("Z Project...", "projection=[Sum Slices]");
saveAs("Tiff", quantified + "/temp/" + "SUM - C=1.tif");
selectWindow(fileName + ".czi - C=2");
run("Z Project...", "projection=[Sum Slices]");
saveAs("Tiff", quantified + "/temp/" + "SUM - C=2.tif");
selectWindow(fileName + ".czi - C=3");
run("Z Project...", "projection=[Sum Slices]");
saveAs("Tiff", quantified + "/temp/" + "SUM - C=3.tif");

//Measurement using starDist. Roi was selected using C=3 Channel (In this case, DAPI).
selectWindow("SUM - C=3.tif");
run("Command From Macro", "command=[de.csbdresden.stardist.StarDist2D], args=['input':'SUM - C=3.tif', 'modelChoice':'Versatile (fluorescent nuclei)', 'normalizeInput':'true', 'percentileBottom':'1.0', 'percentileTop':'99.8', 'probThresh':'0.479071', 'nmsThresh':'0.2', 'outputType':'Both', 'nTiles':'1', 'excludeBoundary':'25', 'roiPosition':'Automatic', 'verbose':'false', 'showCsbdeepProgress':'false', 'showProbAndDist':'false'], process=[false]");
selectWindow("Label Image");
roiManager("Show All with labels");

roiManager("Deselect");

run("Set Measurements...", "area mean min integrated display redirect=[SUM - C=3.tif] decimal=3");
roiManager("Measure");
run("Set Measurements...", "area mean min integrated display redirect=[SUM - C=2.tif] decimal=3");
roiManager("Measure");
run("Set Measurements...", "area mean min integrated display redirect=[SUM - C=1.tif] decimal=3");
roiManager("Measure");
run("Set Measurements...", "area mean min integrated display redirect=[SUM - C=0.tif] decimal=3");
roiManager("Measure");

selectWindow("SUM - C=0.tif");
run("Brightness/Contrast...");
setMinAndMax(0, 1500);

selectWindow("SUM - C=1.tif");
run("Brightness/Contrast...");
setMinAndMax(0, 1500);

selectWindow("SUM - C=2.tif");
run("Brightness/Contrast...");
setMinAndMax(0, 1500);

selectWindow("SUM - C=3.tif");
run("Brightness/Contrast...");
setMinAndMax(0, 1500);

run("Merge Channels...", "c3=[SUM - C=3.tif] c2=[SUM - C=2.tif] c6=[SUM - C=0.tif] c7=[SUM - C=1.tif] create"); //c6: Magenta, c3: Blue, c7: Yellow, c2: Green

run("Stack to RGB");
saveAs("Tiff", quantified + "/Images/" + fileName +"(RGB).tif");

selectWindow("Composite");
run("Stack to Images");

selectWindow("Composite-0001");
saveAs("tif", quantified + "/Images/" + fileName + " SUM - C=2.tif");

selectWindow("Composite-0002");
saveAs("tif", quantified + "/Images/" + fileName + " SUM - C=3.tif");

selectWindow("Composite-0003");
saveAs("tif", quantified + "/Images/" + fileName + " SUM - C=0.tif");

selectWindow("Composite-0004");
saveAs("tif", quantified + "/Images/" + fileName + " SUM - C=1.tif");

selectWindow("Label Image");
saveAs("tif", quantified + "/Images/" + fileName + " ROI.tif");

saveAs("Results", quantified + "/Results/" + fileName + "_Results.csv");  
roiManager("Save", quantified + "/Roisets/" + fileName + "_RoiSet.zip");

close("Results");

close("*.czi*");
close("SUM*.tif");
close("*(RGB)*");
close("*ROI*");
close("ROI Manager");

//Get background values

selectWindow(fileName + " SUM - C=3.tif");
run("Duplicate..."," ");
selectWindow(fileName + " SUM - C=3-1.tif");

run("Command From Macro", "command=[de.csbdresden.stardist.StarDist2D], args=['input':'SUM - C=3-1.tif', 'modelChoice':'Versatile (fluorescent nuclei)', 'normalizeInput':'true', 'percentileBottom':'1.0', 'percentileTop':'99.80000000000001', 'probThresh':'0.479071', 'nmsThresh':'0.3', 'outputType':'ROI Manager', 'nTiles':'1', 'excludeBoundary':'0', 'roiPosition':'Automatic', 'verbose':'false', 'showCsbdeepProgress':'false', 'showProbAndDist':'false'], process=[false]");

roiManager("Show All");
setOption("BlackBackground", false);

run("Convert to Mask");

run("Options...", "iterations=5 count=1");
run("Dilate");
run("Fill Holes");
run("32-bit");

saveAs("tif", quantified + "/Background/" + fileName + " Mask.tif");

selectWindow(fileName + " Mask.tif");

setThreshold(0, 254, "raw");
run("NaN Background");

//C3
imageCalculator("Add create 32-bit", fileName + " SUM - C=3.tif", fileName + " Mask.tif");
selectImage("Result of " + fileName + " SUM - C=3.tif");

saveAs("tif", quantified + "/Background/" + fileName + " background - C=3.tif");

selectWindow(fileName + " background - C=3.tif");
run("Set Measurements...", "area mean modal min integrated display redirect=None decimal=3");
run("Measure");
close();

//C2
imageCalculator("Add create 32-bit", fileName + " SUM - C=2.tif", fileName + " Mask.tif");
selectImage("Result of " + fileName + " SUM - C=2.tif");

saveAs("tif", quantified + "/Background/" + fileName + " background - C=2.tif");

selectWindow(fileName + " background - C=2.tif");
run("Set Measurements...", "area mean modal min integrated display redirect=None decimal=3");
run("Measure");
close();


//C1
imageCalculator("Add create 32-bit", fileName + " SUM - C=1.tif", fileName + " Mask.tif");
selectImage("Result of " + fileName + " SUM - C=1.tif");

saveAs("tif", quantified + "/Background/" + fileName + " background - C=1.tif");

selectWindow(fileName + " background - C=1.tif");
run("Set Measurements...", "area mean modal min integrated display redirect=None decimal=3");
run("Measure");
close();

//C0
imageCalculator("Add create 32-bit", fileName + " SUM - C=0.tif", fileName + " Mask.tif");
selectImage("Result of " + fileName + " SUM - C=0.tif");

saveAs("tif", quantified + "/Background/" + fileName + " background - C=0.tif");

selectWindow(fileName + " background - C=0.tif");
run("Set Measurements...", "area mean modal min integrated display redirect=None decimal=3");
run("Measure");
close();

saveAs("Results", background + "/Background_Results/" + fileName + "_background.csv");  

close("Results");
run("Close All");

} // end of loop

run("Quit");
