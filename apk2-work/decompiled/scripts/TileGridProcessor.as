package
{
   import engine.MTileGrid;
   
   public class TileGridProcessor
   {
      
      private static var itt:Vector.<int>;
      
      public static const LOCKED:int = 1;
      
      public static const UNLOCKED:int = 2;
      
      public var types:Array;
      
      private var grid:MTileGrid;
      
      public function TileGridProcessor()
      {
         super();
         types = new Array("locked","unlocked");
         itt = new Vector.<int>(16,true);
         itt[0] = 1;
         itt[1] = 2;
      }
      
      public function imageToType(param1:int) : uint
      {
         try
         {
            return itt[param1];
         }
         catch(e:Error)
         {
         }
         return 0;
      }
      
      public function onTileEditCallback(param1:MTileGrid, param2:Number, param3:Number, param4:int) : void
      {
         if(param4 == 0)
         {
            param1.setTile(param2,param3,-1);
         }
         else if(param4 == 1)
         {
            param1.setTile(param2,param3,0);
         }
         if(param4 == 2)
         {
            param1.setTile(param2,param3,1);
         }
      }
      
      private function cellType(param1:Number, param2:Number) : uint
      {
         try
         {
            return imageToType(grid.getTile(param1,param2));
         }
         catch(e:Error)
         {
         }
         return 0;
      }
   }
}

