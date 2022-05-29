//Batch processing of Quantification

//Make a input folder that contains image files only. Make output folder containing a folder called "images" inside. 


Dialog.create("Information");
Dialog.setInsets(0, 0, 0);
Dialog.addMessage("Choose input folder");
Dialog.show();

input = getDirectory("/Volumes/Expansion/"); //assign input folder

Dialog.create("Information");
Dialog.setInsets(0, 0, 0);
Dialog.addMessage("Choose output folder");
Dialog.addMessage("Output folder needs another folder named 'images' inside");
Dialog.show();

output = getDirectory("/Volumes/Expansion/"); //assign output folder


list = getFileList(input); //get list of files

for (image=0; image<list.length; image++){ //start of loop for opening images
full = input + list[image]; //reads the images sequentially from the list array

path = input + list[image];
print(path);
run("Bio-Formats Importer", "open=["+ path +"] autoscale color_mode=Default open_all_series quiet display_metadata rois_import=[ROI manager] split_channels view=[Standard ImageJ]) stack_order=Default");

fileName = File.nameWithoutExtension;
selectWindow(fileName + ".czi - C=0");
run("Z Project...", "projection=[Sum Slices]");
saveAs("Tiff", "SUM - C=0.tif");
selectWindow(fileName + ".czi - C=1");
run("Z Project...", "projection=[Sum Slices]");
saveAs("Tiff", "SUM - C=1.tif");
selectWindow(fileName + ".czi - C=2");
run("Z Project...", "projection=[Sum Slices]");
saveAs("Tiff", "SUM - C=2.tif");


//Measurement using starDist. Roi was selected using C=2 Channel (In this case, DAPI).
selectWindow("SUM - C=2.tif");
run("Command From Macro", "command=[de.csbdresden.stardist.StarDist2D], args=['input':'SUM - C=2.tif', 'modelChoice':'Versatile (fluorescent nuclei)', 'normalizeInput':'true', 'percentileBottom':'1.0', 'percentileTop':'99.8', 'probThresh':'0.479071', 'nmsThresh':'0.2', 'outputType':'Both', 'nTiles':'1', 'excludeBoundary':'40', 'roiPosition':'Automatic', 'verbose':'false', 'showCsbdeepProgress':'false', 'showProbAndDist':'false'], process=[false]");
selectWindow("Label Image");

run("Set Measurements...", "area mean min integrated display redirect=[SUM - C=2.tif] decimal=3");
roiManager("Deselect");
roiManager("Measure");
run("Set Measurements...", "area mean min integrated display redirect=[SUM - C=1.tif] decimal=3");
roiManager("Measure");
run("Set Measurements...", "area mean min integrated display redirect=[SUM - C=0.tif] decimal=3");
roiManager("Measure");

selectWindow("SUM - C=0.tif");
run("Brightness/Contrast...");
setMinAndMax(0, 200000);

selectWindow("SUM - C=1.tif");
run("Brightness/Contrast...");
setMinAndMax(0, 200000);

selectWindow("SUM - C=2.tif");
run("Brightness/Contrast...");
setMinAndMax(0, 200000);

run("Merge Channels...", "c3=[SUM - C=2.tif] c6=[SUM - C=0.tif] c7=[SUM - C=1.tif] create");

run("Stack to RGB");
saveAs("Tiff", output + "/images/" + fileName +"(RGB).tif");

selectWindow("Composite");
run("Stack to Images");

selectWindow("Composite-0001");
saveAs("tif", output + "/images/" + fileName + " SUM - C=2.tif");

selectWindow("Composite-0002");
saveAs("tif", output + "/images/" + fileName + " SUM - C=0.tif");

selectWindow("Composite-0003");
saveAs("tif", output + "/images/" + fileName + " SUM - C=1.tif");

saveAs("Results", output + fileName + "_Results.csv");
roiManager("Save", output + fileName + "_RoiSet.zip");

run("Close All");

selectWindow("Results"); 
run("Close");

close("ROI Manager");
close("Results");
} // end of loop

run("Quit");