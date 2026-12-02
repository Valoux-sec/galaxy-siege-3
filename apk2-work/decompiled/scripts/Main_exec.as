package
{
   import engine.MEngine;
   import engine.MStage;
   import engine.ads.GoogleAnality;
   import engine.ads.HiscoreManager;
   import engine.system.Settings;
   
   [SWF(width="820",height="480",backgroundColor="#000000",frameRate="60")]
   public class Main_exec extends MEngine
   {
      
      private static var refToClasses:GameObjectsSWC;
      
      public static const text:Class = text_txt;
      
      public static const sceneslib:Class = scenes_xml$7806828c04c8009715d9561caa9dc1b7885904130;
      
      public static const objectslib:Class = objects_xml$86276a2da4c3d3366e583faccb2d5d1c1210259055;
      
      public static const reflections:Class = reflections_xml$f6ef58b2c0a0ed8c0611b08338f00bef1360909683;
      
      public static const greest:Class = greest_xml;
      
      public static const classes:Class = classes_xml$68c6afa065b278c575fcf31a0595d96a185200765;
      
      public static const sounds:Class = sounds_xml;
      
      public static const fonts:Class = fonts_xml;
      
      public function Main_exec()
      {
         super();
         stop();
         MEngine.c_text = text;
         MEngine.c_sceneslib = sceneslib;
         MEngine.c_objectslib = objectslib;
         MEngine.c_reflections = reflections;
         MEngine.c_greest = greest;
         MEngine.c_classes = classes;
         MEngine.c_sounds = sounds;
         MEngine.c_fonts = fonts;
         Settings.init("galaxysiege2");
         HiscoreManager.init();
         GoogleAnality.init(this,"UA-53660373-1","UA-53660373-2");
      }
      
      override public function init() : void
      {
         MStage.showItSceneNow("mainMenu");
      }
   }
}

