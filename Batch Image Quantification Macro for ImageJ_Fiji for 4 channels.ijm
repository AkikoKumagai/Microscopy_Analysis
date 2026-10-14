//=====================================================================
// Batch Image Quantification Macro for ImageJ/Fiji
//=====================================================================
//
// PURPOSE
// --------------------------------------------------------------------
// This macro performs automated batch quantification of multi-channel
// microscopy images (.czi files) using StarDist-based nuclear
// segmentation.
//
// Fiji Version: 2.16.0/1.54p
// Required plugins: Bioformats, StarDist
// Input folder: a folder containing multiple czi files
//
// WORKFLOW
// --------------------------------------------------------------------
// 1. Import all image files from the selected input directory.
// 2. Split channels using Bio-Formats.
// 3. Generate a SUM Z-projection for each channel.
// 4. Use the DAPI channel to identify nuclei with StarDist.
// 5. Create ROIs corresponding to individual nuclei.
// 6. Measure fluorescence intensity for each ROI in all channels.
// 7. Generate merged RGB images and ROI overlay images.
// 8. Save measurement tables and ROI sets.
// 9. Estimate background fluorescence for each channel using a
// nuclear mask generated from the DAPI channel.
// 10. Save background measurements.
//
// INPUT
// --------------------------------------------------------------------
// Input folder should contain ONLY image files to be analyzed.
//
// OUTPUT DIRECTORY STRUCTURE
// --------------------------------------------------------------------
// Quantified/
// │
// ├── Results/
// │ Per-cell fluorescence measurements
// │
// ├── RoiSets/
// │ ROI Manager files (.zip)
// │
// ├── Images/
// │ RGB merged images
// │ Individual channel projections
// │ ROI overlay images
// │
// ├── Background/
// │ ├── Masks
// │ └── Background_Results/
// │ Background measurements
// │
// └── temp/
// Temporary projection images
//
// CHANNEL ASSIGNMENT
// --------------------------------------------------------------------
// Verify channel order in Bio-Formats metadata before running.
// If you are quantifying three-channel images, assign C=0, C=1, C=2 channels. C=2 would be DAPI. 
// Use C2 channel for ROI and background mask.
//
// Example:
// C=0 : Chk1
// C=1 : EdU
// C=2 : γH2AX
// C=3 : DAPI
//
// IMPORTANT:
// Lines that reference "C=3" assume DAPI is channel 3.
// If DAPI is located in another channel, update all
// DAPI-dependent commands accordingly.
//
// STARDIST SEGMENTATION
// --------------------------------------------------------------------
// Model:
// Versatile (fluorescent nuclei)
//
// Segmentation is performed on the DAPI SUM projection.
// ROIs correspond to individual nuclei.
//
// MEASUREMENTS RECORDED
// --------------------------------------------------------------------
// Area
// Mean intensity
// Minimum intensity
// Integrated density
//
// Measurements are obtained independently for each ROI in
// every fluorescence channel.
//
// DISPLAY SETTINGS
// --------------------------------------------------------------------
// These settings affect ONLY exported visualization images.
// They do NOT affect quantitative measurements.
//
// Adjust exposure values if images appear over- or under-exposed:
//
// setMinAndMax(0,1500)
//
// To adjust display brightness, modify the setMinAndMax()
// commands in the "DISPLAY SETTINGS FOR OUTPUT IMAGES"
// section below.
//
// RGB MERGE SETTINGS
// --------------------------------------------------------------------
// Current pseudocolor assignments:
//
// c3 = Blue
// c2 = Green
// c6 = Magenta
// c7 = Yellow
//
// Modify Merge Channels command if different colors are desired.
//
// BACKGROUND CALCULATION
// --------------------------------------------------------------------
// Background is estimated using a mask derived from DAPI-positive
// nuclei.
//
// Steps:
// 1. Segment nuclei from the DAPI image using StarDist.
// 2. Convert nuclei to a binary mask.
// 3. Dilate mask to remove nuclear signal.
// 4. Fill holes.
// 5. Convert excluded regions to NaN.
// 6. Measure remaining pixels as background.
//
// Background measurements generated:
//
// Area
// Mean intensity
// Modal intensity
// Minimum intensity
// Integrated density
//
// REQUIRED FIJI PLUGINS
// --------------------------------------------------------------------
// Bio-Formats Importer
// StarDist
//
// TESTED IMAGE FORMAT
// --------------------------------------------------------------------
// Zeiss .czi files
//
// AUTHOR NOTES
// --------------------------------------------------------------------
// Quantification is performed on SUM projections.
// Visualization images are generated for reference only.
// Quantitative values are obtained from original image intensities
// and are not influenced by display brightness/contrast settings.
//
// For 3-channel images where C=2 is DAPI, the main changes are:
// Remove all references to C=3.
// Use C=2 for StarDist segmentation and background mask generation.
// Measure only C=2, C=1, and C=0.
// Update the RGB merge command for three channels.
//
//=====================================================================

Dialog.create("Information");
Dialog.setInsets(0, 0, 0);
Dialog.addMessage("Choose input folder");
Dialog.show();

input = getDirectory("Choose input folder"); //assign input folder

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

// Generate SUM projections for all channels.
// These projected images will be used for segmentation,
// quantification, and output figures.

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

// Segment nuclei using StarDist on DAPI channel.
// Each detected nucleus becomes an ROI in ROI Manager.

selectWindow("SUM - C=3.tif");
run("Command From Macro", "command=[de.csbdresden.stardist.StarDist2D], args=['input':'SUM - C=3.tif', 'modelChoice':'Versatile (fluorescent nuclei)', 'normalizeInput':'true', 'percentileBottom':'1.0', 'percentileTop':'99.8', 'probThresh':'0.479071', 'nmsThresh':'0.2', 'outputType':'Both', 'nTiles':'1', 'excludeBoundary':'25', 'roiPosition':'Automatic', 'verbose':'false', 'showCsbdeepProgress':'false', 'showProbAndDist':'false'], process=[false]");
selectWindow("Label Image");
roiManager("Show All with labels");

roiManager("Deselect");

// Measure fluorescence within every ROI.
// The same set of ROIs is measured sequentially on all channels.

run("Set Measurements...", "area mean min integrated display redirect=[SUM - C=3.tif] decimal=3");
roiManager("Measure");
run("Set Measurements...", "area mean min integrated display redirect=[SUM - C=2.tif] decimal=3");
roiManager("Measure");
run("Set Measurements...", "area mean min integrated display redirect=[SUM - C=1.tif] decimal=3");
roiManager("Measure");
run("Set Measurements...", "area mean min integrated display redirect=[SUM - C=0.tif] decimal=3");
roiManager("Measure");

//===================================================
// DISPLAY SETTINGS FOR OUTPUT IMAGES
//===================================================
 
// C0
selectWindow("SUM - C=0.tif");
run("Brightness/Contrast...");
setMinAndMax(0, 1500);

// C1
selectWindow("SUM - C=1.tif");
run("Brightness/Contrast...");
setMinAndMax(0, 1500);

// C2
selectWindow("SUM - C=2.tif");
run("Brightness/Contrast...");
setMinAndMax(0, 1500);

// C3
selectWindow("SUM - C=3.tif");
run("Brightness/Contrast...");
setMinAndMax(0, 1500);

// Create a composite RGB image for visual inspection only.
// Quantification does not use this merged image.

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

// Generate nuclear exclusion mask for background estimation.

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

// Measure fluorescence outside nuclear regions.
// These values can be used for background subtraction.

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
